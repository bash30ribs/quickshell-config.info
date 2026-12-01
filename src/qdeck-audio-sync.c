/*
 * QDeck: Real-time PipeWire audio analyzer with 50% Hann-overlap FFT,
 * volume-invariant multi-band onset strength, and octave-resolved autocorrelation BPM.
 * Connects to the active default sink monitor via libpulse + FFTW3f.
 * Emits (~47 Hz when audio active):
 *   "<level> <bass> <beat> <bps> <bpm> <conf> <mid> <treble>\n"
 */
#define _POSIX_C_SOURCE 200809L

#include <fftw3.h>
#include <math.h>
#include <pulse/mainloop-signal.h>
#include <pulse/pulseaudio.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

#define SAMPLE_RATE 48000
#define CHANNELS 2
#define FFT_SIZE 1024
#define HOP_SIZE 512 /* 50% overlap for flat Hann window energy response (93.75 Hz) */
#define HOP_HZ ((float)SAMPLE_RATE / (float)HOP_SIZE)
#define BINS (FFT_SIZE / 2 + 1)

/* ~5.46s onset-strength history ring at 93.75 Hz */
#define OSS_LEN 512
#define LAG_MIN 29  /* ~194.0 BPM ceiling */
#define LAG_MAX 104 /* ~54.1 BPM floor */

static volatile sig_atomic_t g_reset_tempo_requested = 0;

typedef struct {
    pa_mainloop *mainloop;
    pa_mainloop_api *api;
    pa_context *ctx;
    pa_stream *stream;
    char current_source[512];

    float ring[FFT_SIZE];
    float ring_side[FFT_SIZE];
    int ring_pos;
    int hop_accum;

    float hann[FFT_SIZE];
    float *fft_in;
    fftwf_complex *fft_out;
    fftwf_plan plan;
    float prev_log_mag[BINS];
    float flux_ma;

    float oss_ring[OSS_LEN];
    int oss_pos;
    int oss_filled;
    int hop_counter;
    float bpm_hist[5];
    int bpm_hist_pos;
    int bpm_hist_count;
    int confirm_streak;

    /* Volume-invariant AGC & dynamic envelope followers */
    float agc_rms;
    float rms_peak;
    float bass_peak;
    float mid_peak;
    float treble_peak;
    float beat_flux_mean;

    float level_env;
    float bass_env;
    float mid_env;
    float treble_env;
    float beat_env;
    float confirmed_bps; /* beats per second (1.0 = 60 BPM, 2.0 = 120 BPM) */
    float tempo_conf;

    double last_onset_sec;
    double last_emit_sec;
    int silent_frames;
    int settled_emitted;
} App;

static float clampf(float v, float lo, float hi) {
    if (v < lo) return lo;
    if (v > hi) return hi;
    return v;
}

static double now_monotonic(void) {
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return (double)ts.tv_sec + (double)ts.tv_nsec * 1e-9;
}

static void on_sig(pa_mainloop_api *a, pa_signal_event *e, int sig, void *userdata) {
    (void)e;
    (void)sig;
    App *app = (App *)userdata;
    if (app && app->mainloop) {
        pa_mainloop_quit(app->mainloop, 0);
    } else if (a) {
        a->quit(a, 0);
    }
}

static void on_usr1(pa_mainloop_api *a, pa_signal_event *e, int sig, void *userdata) {
    (void)a;
    (void)e;
    (void)sig;
    (void)userdata;
    g_reset_tempo_requested = 1;
}

static void reset_tempo_state(App *app) {
    app->oss_pos = 0;
    app->oss_filled = 0;
    app->bpm_hist_pos = 0;
    app->bpm_hist_count = 0;
    app->confirm_streak = 0;
    app->tempo_conf = 0.0f;
    app->confirmed_bps = 1.15f;
    app->flux_ma = 0.0f;
    app->beat_flux_mean = 0.25f;
    memset(app->oss_ring, 0, sizeof(app->oss_ring));
}

static float median5(const float *arr, int count) {
    float tmp[5];
    int n = count < 5 ? count : 5;
    if (n <= 0) return 72.0f;
    for (int i = 0; i < n; i++) tmp[i] = arr[i];
    for (int i = 0; i < n - 1; i++) {
        for (int j = i + 1; j < n; j++) {
            if (tmp[j] < tmp[i]) {
                float t = tmp[i];
                tmp[i] = tmp[j];
                tmp[j] = t;
            }
        }
    }
    return tmp[n / 2];
}

/* Estimate true periodic BPM from sliding 5.5s multi-band onset strength signal */
static void update_tempo_estimate(App *app) {
    int n = app->oss_filled < OSS_LEN ? app->oss_filled : OSS_LEN;
    if (n < 120) {
        /* Need at least ~1.28s of active audio history before confirming tempo */
        app->tempo_conf = 0.0f;
        return;
    }

    double sig[OSS_LEN];
    float raw_sig[OSS_LEN];
    double prefix[OSS_LEN + 1];
    int start = (app->oss_pos - n + OSS_LEN) % OSS_LEN;
    prefix[0] = 0.0;
    for (int i = 0; i < n; i++) {
        float v = app->oss_ring[(start + i) % OSS_LEN];
        raw_sig[i] = v;
        prefix[i + 1] = prefix[i] + (double)v;
    }

    /* Zero-phase local mean subtraction (+-24 hops) removes slow dynamics drift */
    double mean = 0.0;
    const int half_w = 24;
    for (int i = 0; i < n; i++) {
        int lo = (i - half_w > 0) ? (i - half_w) : 0;
        int hi = (i + half_w + 1 < n) ? (i + half_w + 1) : n;
        double local_avg = (prefix[hi] - prefix[lo]) / (double)(hi - lo);
        double hp = (double)raw_sig[i] - local_avg * 0.50;
        if (hp < 0.0) hp = 0.0;
        sig[i] = hp;
        mean += hp;
    }
    mean /= (double)n;

    double r0 = 0.0;
    for (int i = 0; i < n; i++) {
        sig[i] -= mean;
        r0 += sig[i] * sig[i];
    }

    /* Scale-invariant variation check: filters flat drones while remaining volume-independent */
    float std_dev = sqrtf((float)(r0 / (double)n));
    float coeff_var = std_dev / (float)(mean + 1e-4);
    if (r0 < 1e-5 || coeff_var < 0.20f) {
        app->tempo_conf = 0.0f;
        if (app->confirm_streak > 0) app->confirm_streak--;
        app->confirmed_bps += (1.10f - app->confirmed_bps) * 0.08f;
        return;
    }

    double acf[OSS_LEN];
    int max_acf_lag = (int)(n * 0.72f);
    if (max_acf_lag > LAG_MAX * 3 + 2) max_acf_lag = LAG_MAX * 3 + 2;
    if (max_acf_lag >= n - 8) max_acf_lag = n - 8;

    for (int lag = 1; lag <= max_acf_lag; lag++) {
        double sum = 0.0;
        int pairs = n - lag;
        for (int i = 0; i < pairs; i++) {
            sum += sig[i] * sig[i + lag];
        }
        acf[lag] = (sum * (double)n / (double)pairs) / r0;
    }

    int max_cand_lag = (int)(n * 0.56f);
    if (max_cand_lag > 98) max_cand_lag = 98; /* ~57.4 BPM floor */

    int best_lag = 50; /* ~112 BPM fallback */
    double best_score = -1.0;
    double best_raw = 0.0;
    double avg_pos_acf = 0.0;
    int pos_count = 0;

    const int lag_min = 31; /* ~181.5 BPM ceiling */
    for (int lag = lag_min; lag <= max_cand_lag && lag <= max_acf_lag; lag++) {
        if (acf[lag] > 0.0) {
            avg_pos_acf += acf[lag];
            pos_count++;
        }
    }
    avg_pos_acf = (pos_count > 0) ? (avg_pos_acf / (double)pos_count) : 0.0;

    for (int lag = lag_min; lag <= max_cand_lag && lag <= max_acf_lag; lag++) {
        double r = acf[lag];
        if (r <= 0.05) continue;

        /* Harmonic reinforcement across 2x & 3x periods confirms steady meter */
        double h2 = (lag * 2 <= max_acf_lag && acf[lag * 2] > 0.0) ? acf[lag * 2] : 0.0;
        double h3 = (lag * 3 <= max_acf_lag && acf[lag * 3] > 0.0) ? acf[lag * 3] : 0.0;
        double score = r + 0.35 * h2 + 0.15 * h3;

        float bpm_cand = (HOP_HZ * 60.0f) / (float)lag;
        /* Penalize double-time only if double-period is strongly asymmetric & fast */
        if (lag * 2 <= max_acf_lag && acf[lag * 2] > r * 1.45 && bpm_cand > 135.0f) {
            score *= 0.72;
        }

        /* Perceptual log-Gaussian prior centered around 116 BPM */
        float oct_dist = log2f(bpm_cand / 116.0f);
        double prior = exp(-0.5 * (double)(oct_dist * oct_dist) / (0.46 * 0.46));
        score *= (0.52 + 0.48 * prior);

        if (score > best_score) {
            best_score = score;
            best_lag = lag;
            best_raw = r;
        }
    }

    /* Octave refinement: resolve half-tempo lock when true beat pulses at half-lag */
    if (best_lag > 64) {
        int hl = (int)lrintf((float)best_lag * 0.5f);
        int lo_l = (hl - 1 > lag_min) ? (hl - 1) : lag_min;
        int hi_l = (hl + 1 < max_cand_lag) ? (hl + 1) : max_cand_lag;
        if (lo_l <= hi_l && hi_l <= max_acf_lag) {
            int hl_idx = lo_l;
            double hl_peak = acf[lo_l];
            for (int k = lo_l + 1; k <= hi_l; k++) {
                if (acf[k] > hl_peak) {
                    hl_peak = acf[k];
                    hl_idx = k;
                }
            }
            float hl_bpm = (HOP_HZ * 60.0f) / (float)hl_idx;
            if (hl_bpm <= 172.0f && hl_peak >= fmax(0.28, best_raw * 0.44)) {
                best_lag = hl_idx;
                best_raw = hl_peak;
            }
        }
    }

    /* Parabolic interpolation for sub-frame BPM accuracy */
    float frac_lag = (float)best_lag;
    if (best_lag > lag_min && best_lag < max_cand_lag && best_lag + 1 <= max_acf_lag) {
        double y0 = acf[best_lag - 1];
        double y1 = acf[best_lag];
        double y2 = acf[best_lag + 1];
        double denom = 2.0 * (y0 - 2.0 * y1 + y2);
        if (fabs(denom) > 1e-6) {
            float delta = clampf((float)((y0 - y2) / denom), -0.5f, 0.5f);
            frac_lag += delta;
        }
    }

    double prominence = best_raw - avg_pos_acf;
    float raw_conf = clampf((float)(best_raw * 0.78 + fmax(0.0, prominence) * 0.85), 0.0f, 1.0f);
    app->tempo_conf = raw_conf;

    /* Lock tempo whenever periodic peak clearly rises above background correlation */
    if (best_raw >= 0.16 && prominence >= 0.06) {
        float est_bpm = clampf((HOP_HZ * 60.0f) / frac_lag, 54.0f, 185.0f);

        /* Reject single-frame octave jumps once already locked unless confirmed consecutively */
        if (app->confirm_streak >= 3) {
            float prev_med = median5(app->bpm_hist, app->bpm_hist_count);
            float ratio = est_bpm / fmaxf(prev_med, 40.0f);
            if ((ratio > 1.85f || ratio < 0.54f) && raw_conf < 0.45f) {
                /* Fold harmonic candidate back toward confirmed octave if weak */
                if (ratio > 1.85f && est_bpm * 0.5f >= 54.0f) est_bpm *= 0.5f;
                else if (ratio < 0.54f && est_bpm * 2.0f <= 194.0f) est_bpm *= 2.0f;
            }
        }

        app->bpm_hist[app->bpm_hist_pos] = est_bpm;
        app->bpm_hist_pos = (app->bpm_hist_pos + 1) % 5;
        if (app->bpm_hist_count < 5) app->bpm_hist_count++;
        if (app->confirm_streak < 24) app->confirm_streak++;

        if (app->confirm_streak >= 2) {
            float med_bpm = median5(app->bpm_hist, app->bpm_hist_count);
            float target_bps = clampf(med_bpm / 60.0f, 0.90f, 3.23f);
            /* Converge promptly right after lock (~1.5s), then smooth steadily */
            float alpha = (app->confirm_streak <= 6) ? 0.36f : 0.18f;
            app->confirmed_bps += (target_bps - app->confirmed_bps) * alpha;
        }
    } else {
        /* Beatless ambient or unrhythmic passage: gently relax */
        if (app->confirm_streak > 0) app->confirm_streak--;
        app->confirmed_bps += (1.10f - app->confirmed_bps) * 0.08f;
    }
}

static void process_hop(App *app) {
    if (g_reset_tempo_requested) {
        g_reset_tempo_requested = 0;
        reset_tempo_state(app);
    }

    double sum_sq = 0.0;
    for (int i = 0; i < FFT_SIZE; i++) {
        int idx = (app->ring_pos + i) % FFT_SIZE;
        float s = app->ring[idx];
        float ss = app->ring_side[idx];
        sum_sq += 0.5 * ((double)s * (double)s + (double)ss * (double)ss);
        app->fft_in[i] = s * app->hann[i];
    }

    float rms = sqrtf((float)(sum_sq / (double)FFT_SIZE));
    fftwf_execute(app->plan);

    double t = now_monotonic();

    /* Silence gate (-96 dBFS): keeps low-volume music fully active */
    if (rms < 1.5e-5f) {
        app->silent_frames++;
        app->level_env *= 0.78f;
        app->bass_env *= 0.75f;
        app->mid_env *= 0.75f;
        app->treble_env *= 0.75f;
        app->beat_env *= 0.72f;
        app->oss_ring[app->oss_pos] = 0.0f;
        app->oss_pos = (app->oss_pos + 1) % OSS_LEN;

        /* Only drop locked tempo if silence persists > ~0.55s (pause / between tracks) */
        if (app->silent_frames == 52) {
            app->confirm_streak = 0;
            app->tempo_conf = 0.0f;
            app->oss_filled = 0;
            app->bpm_hist_count = 0;
        }
        if (app->silent_frames >= 52) {
            app->confirmed_bps += (1.10f - app->confirmed_bps) * 0.08f;
        }

        if (app->silent_frames < 60 || !app->settled_emitted) {
            if ((t - app->last_emit_sec) >= 0.020) {
                app->last_emit_sec = t;
                float bpm = app->confirmed_bps * 60.0f;
                if (app->level_env < 0.004f && app->bass_env < 0.004f && app->beat_env < 0.004f) {
                    printf("0.000 0.000 0.000 1.100 66.0 0.000 0.000 0.000\n");
                    app->settled_emitted = 1;
                } else {
                    printf("%.3f %.3f %.3f %.3f %.1f %.3f %.3f %.3f\n",
                           app->level_env, app->bass_env, app->beat_env,
                           app->confirmed_bps, bpm, app->tempo_conf,
                           app->mid_env, app->treble_env);
                }
                fflush(stdout);
            }
        }
        return;
    }

    /* Fresh phrase after real silence pause -> clear stale beat history immediately */
    if (app->silent_frames >= 45) {
        app->oss_filled = 0;
        app->confirm_streak = 0;
        app->bpm_hist_count = 0;
    }
    app->silent_frames = 0;
    app->settled_emitted = 0;

    /* Volume-invariant AGC baseline (tracks average playback volume smoothly) */
    if (rms > app->agc_rms)
        app->agc_rms += (rms - app->agc_rms) * 0.14f;
    else
        app->agc_rms += (rms - app->agc_rms) * 0.015f;
    float spec_scale = 1.0f / fmaxf(app->agc_rms * 28.0f, 1e-4f);

    /* Extract 4 logarithmic frequency bands & volume-invariant multi-band onset flux */
    float bass_energy = 0.0f;
    float mid_energy = 0.0f;
    float treble_energy = 0.0f;
    float beat_flux = 0.0f;

    for (int k = 1; k <= 179 && k < BINS; k++) {
        float re = app->fft_out[k][0];
        float im = app->fft_out[k][1];
        float mag = sqrtf(re * re + im * im);
        float logm = log1pf(mag * spec_scale);

        if (k <= 4) {
            bass_energy += mag;
        } else if (k <= 42) {
            mid_energy += mag;
        } else {
            treble_energy += mag;
        }

        float diff = logm - app->prev_log_mag[k];
        if (diff > 0.0f) {
            float w = (k <= 4) ? 1.65f : ((k <= 14) ? 1.30f : ((k <= 55) ? 0.85f : 0.40f));
            beat_flux += w * diff;
        }
        /* Fast attack / moderate release spectral memory sharpens transients */
        app->prev_log_mag[k] = app->prev_log_mag[k] * 0.35f + logm * 0.65f;
    }

    bass_energy /= 4.0f;
    mid_energy /= 38.0f;
    treble_energy /= 137.0f;

    /* Store raw weighted flux so update_tempo_estimate applies zero-phase local mean filter */
    app->flux_ma = app->flux_ma * 0.90f + beat_flux * 0.10f;
    float rectified_flux = fmaxf(0.0f, beat_flux - app->flux_ma * 0.55f);

    app->oss_ring[app->oss_pos] = beat_flux;
    app->oss_pos = (app->oss_pos + 1) % OSS_LEN;
    if (app->oss_filled < OSS_LEN) app->oss_filled++;

    app->hop_counter++;
    if ((app->hop_counter % 8) == 0) {
        update_tempo_estimate(app);
    }

    /* Adaptive rolling peak envelopes */
    app->rms_peak = fmaxf(rms, fmaxf(1e-4f, app->rms_peak * 0.994f));
    app->bass_peak = fmaxf(bass_energy, fmaxf(1e-3f, app->bass_peak * 0.993f));
    app->mid_peak = fmaxf(mid_energy, fmaxf(1e-3f, app->mid_peak * 0.993f));
    app->treble_peak = fmaxf(treble_energy, fmaxf(5e-4f, app->treble_peak * 0.993f));

    float norm_level = clampf(powf(rms / app->rms_peak, 0.72f), 0.0f, 1.0f);
    float norm_bass = clampf(powf(bass_energy / app->bass_peak, 0.76f), 0.0f, 1.0f);
    float norm_mid = clampf(powf(mid_energy / app->mid_peak, 0.78f), 0.0f, 1.0f);
    float norm_treble = clampf(powf(treble_energy / app->treble_peak, 0.80f), 0.0f, 1.0f);

    app->level_env += (norm_level - app->level_env) * ((norm_level > app->level_env) ? 0.52f : 0.18f);
    app->bass_env += (norm_bass - app->bass_env) * ((norm_bass > app->bass_env) ? 0.58f : 0.22f);
    app->mid_env += (norm_mid - app->mid_env) * ((norm_mid > app->mid_env) ? 0.50f : 0.20f);
    app->treble_env += (norm_treble - app->treble_env) * ((norm_treble > app->treble_env) ? 0.48f : 0.20f);

    /* Volume-invariant kick/beat trigger gated sensibly to confirmed tempo */
    app->beat_flux_mean = app->beat_flux_mean * 0.94f + rectified_flux * 0.06f;
    app->beat_env *= 0.76f;
    float min_beat_gap = clampf(0.55f / fmaxf(app->confirmed_bps, 0.85f), 0.20f, 0.58f);
    float beat_thresh = fmaxf(app->beat_flux_mean * 1.85f + 0.05f, 0.28f);
    if (rectified_flux > beat_thresh && (t - app->last_onset_sec) >= (double)min_beat_gap) {
        app->last_onset_sec = t;
        app->beat_env = 1.0f;
    }

    if ((t - app->last_emit_sec) >= 0.020) {
        app->last_emit_sec = t;
        float bpm = app->confirmed_bps * 60.0f;
        if (printf("%.3f %.3f %.3f %.3f %.1f %.3f %.3f %.3f\n",
                   app->level_env, app->bass_env, app->beat_env,
                   app->confirmed_bps, bpm, app->tempo_conf,
                   app->mid_env, app->treble_env) < 0 || fflush(stdout) != 0) {
            if (app->mainloop) pa_mainloop_quit(app->mainloop, 0);
        }
    }
}

static void on_stream_read(pa_stream *s, size_t length, void *userdata) {
    App *app = (App *)userdata;
    (void)length;

    const void *data = NULL;
    size_t nbytes = 0;
    while (pa_stream_peek(s, &data, &nbytes) == 0 && nbytes > 0) {
        if (data) {
            const float *samples = (const float *)data;
            size_t frames = nbytes / (sizeof(float) * CHANNELS);
            for (size_t i = 0; i < frames; i++) {
                float l = samples[i * 2];
                float r = samples[i * 2 + 1];
                /* Asymmetric mono downmix avoids L=-R cancellation while preserving mono gain = 1.0 */
                app->ring[app->ring_pos] = 0.60f * l + 0.40f * r;
                app->ring_side[app->ring_pos] = 0.40f * l + 0.60f * r;
                app->ring_pos = (app->ring_pos + 1) % FFT_SIZE;
                app->hop_accum++;
                if (app->hop_accum >= HOP_SIZE) {
                    app->hop_accum = 0;
                    process_hop(app);
                }
            }
        }
        pa_stream_drop(s);
    }
}

static void on_stream_state(pa_stream *s, void *userdata) {
    App *app = (App *)userdata;
    pa_stream_state_t st = pa_stream_get_state(s);
    if (st == PA_STREAM_FAILED) {
        fprintf(stderr, "qdeck-audio-sync: stream failed\n");
        if (app && app->mainloop) {
            pa_mainloop_quit(app->mainloop, 1);
        }
    }
}

static void connect_monitor_stream(App *app, const char *sink_name) {
    if (!sink_name || !sink_name[0]) return;

    char mon_name[512];
    snprintf(mon_name, sizeof(mon_name), "%s.monitor", sink_name);
    if (strcmp(app->current_source, mon_name) == 0 && app->stream) {
        return;
    }

    if (app->stream) {
        pa_stream_disconnect(app->stream);
        pa_stream_unref(app->stream);
        app->stream = NULL;
    }

    snprintf(app->current_source, sizeof(app->current_source), "%s", mon_name);

    pa_sample_spec ss = {
        .format = PA_SAMPLE_FLOAT32LE,
        .rate = SAMPLE_RATE,
        .channels = CHANNELS,
    };
    app->stream = pa_stream_new(app->ctx, "QDeck Audio Sync", &ss, NULL);
    if (!app->stream) return;

    pa_stream_set_read_callback(app->stream, on_stream_read, app);
    pa_stream_set_state_callback(app->stream, on_stream_state, app);

    pa_buffer_attr attr = {
        .maxlength = (uint32_t)-1,
        .tlength = (uint32_t)-1,
        .prebuf = (uint32_t)-1,
        .minreq = (uint32_t)-1,
        .fragsize = HOP_SIZE * CHANNELS * (uint32_t)sizeof(float),
    };
    pa_stream_connect_record(
        app->stream,
        mon_name,
        &attr,
        (pa_stream_flags_t)(PA_STREAM_ADJUST_LATENCY | PA_STREAM_DONT_INHIBIT_AUTO_SUSPEND)
    );
}

static void on_server_info(pa_context *c, const pa_server_info *i, void *userdata) {
    (void)c;
    App *app = (App *)userdata;
    if (i && i->default_sink_name) {
        connect_monitor_stream(app, i->default_sink_name);
    }
}

static void on_sub_event(pa_context *c, pa_subscription_event_type_t t, uint32_t idx, void *userdata) {
    (void)idx;
    if ((t & PA_SUBSCRIPTION_EVENT_FACILITY_MASK) == PA_SUBSCRIPTION_EVENT_SERVER) {
        pa_operation *op = pa_context_get_server_info(c, on_server_info, userdata);
        if (op) pa_operation_unref(op);
    }
}

static void on_ctx_state(pa_context *c, void *userdata) {
    App *app = (App *)userdata;
    switch (pa_context_get_state(c)) {
        case PA_CONTEXT_READY: {
            pa_context_set_subscribe_callback(c, on_sub_event, app);
            pa_operation *op1 = pa_context_subscribe(c, PA_SUBSCRIPTION_MASK_SERVER, NULL, NULL);
            if (op1) pa_operation_unref(op1);
            pa_operation *op2 = pa_context_get_server_info(c, on_server_info, app);
            if (op2) pa_operation_unref(op2);
            break;
        }
        case PA_CONTEXT_FAILED:
        case PA_CONTEXT_TERMINATED:
            if (app->mainloop) pa_mainloop_quit(app->mainloop, 1);
            break;
        default:
            break;
    }
}

int main(void) {
    signal(SIGPIPE, SIG_IGN);

    App app;
    memset(&app, 0, sizeof(app));
    app.agc_rms = 0.03f;
    app.rms_peak = 0.02f;
    app.bass_peak = 0.10f;
    app.mid_peak = 0.05f;
    app.treble_peak = 0.02f;
    app.beat_flux_mean = 0.25f;
    app.confirmed_bps = 1.15f; /* ~69 BPM calm start until steady pace is confirmed */
    app.last_onset_sec = now_monotonic();
    app.last_emit_sec = 0.0;

    for (int i = 0; i < FFT_SIZE; i++) {
        app.hann[i] = 0.5f * (1.0f - cosf((float)(6.28318530717958647692 * i) / (float)(FFT_SIZE - 1)));
    }
    app.fft_in = fftwf_alloc_real(FFT_SIZE);
    app.fft_out = fftwf_alloc_complex(BINS);
    app.plan = fftwf_plan_dft_r2c_1d(FFT_SIZE, app.fft_in, app.fft_out, FFTW_ESTIMATE);

    app.mainloop = pa_mainloop_new();
    app.api = pa_mainloop_get_api(app.mainloop);
    pa_signal_init(app.api);
    pa_signal_new(SIGINT, on_sig, &app);
    pa_signal_new(SIGTERM, on_sig, &app);
    pa_signal_new(SIGUSR1, on_usr1, &app);

    app.ctx = pa_context_new(app.api, "QDeck Audio Sync");
    pa_context_set_state_callback(app.ctx, on_ctx_state, &app);
    pa_context_connect(app.ctx, NULL, PA_CONTEXT_NOFLAGS, NULL);

    int ret = 0;
    pa_mainloop_run(app.mainloop, &ret);

    if (app.stream) {
        pa_stream_disconnect(app.stream);
        pa_stream_unref(app.stream);
    }
    if (app.ctx) {
        pa_context_disconnect(app.ctx);
        pa_context_unref(app.ctx);
    }
    pa_signal_done();
    pa_mainloop_free(app.mainloop);

    fftwf_destroy_plan(app.plan);
    fftwf_free(app.fft_in);
    fftwf_free(app.fft_out);
    return ret;
}
