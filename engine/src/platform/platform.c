#include "platform/platform.h"

#include <SDL3/SDL.h>
#include <stdarg.h>
#include <stdio.h>
#include <string.h>
#ifdef __EMSCRIPTEN__
#include <emscripten.h>
#endif

static SDL_Window *window;
static SDL_GLContext context;

/* stderr rather than SDL_Log: it reaches CTest pipes on every platform and the browser console on the web. */
void fk_log(const char *fmt, ...) {
    va_list ap;
    va_start(ap, fmt);
    vfprintf(stderr, fmt, ap);
    va_end(ap);
    fputc('\n', stderr);
}

bool fk_platform_open(bool headless) {
    if (headless) SDL_SetHint(SDL_HINT_VIDEO_DRIVER, "offscreen");
    if (!SDL_InitSubSystem(SDL_INIT_VIDEO)) {
        fk_log("cannot start video: %s", SDL_GetError());
        return false;
    }
    SDL_InitSubSystem(SDL_INIT_GAMEPAD); /* optional: without it there are simply no gamepad events */
#ifdef __EMSCRIPTEN__
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_PROFILE_MASK, SDL_GL_CONTEXT_PROFILE_ES);
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_MAJOR_VERSION, 3);
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_MINOR_VERSION, 0);
#else
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_PROFILE_MASK, SDL_GL_CONTEXT_PROFILE_CORE);
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_MAJOR_VERSION, 3);
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_MINOR_VERSION, 3);
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_FLAGS, SDL_GL_CONTEXT_FORWARD_COMPATIBLE_FLAG);
#endif
    SDL_GL_SetAttribute(SDL_GL_DEPTH_SIZE, 24);
    SDL_WindowFlags flags = SDL_WINDOW_OPENGL | (headless ? 0 : SDL_WINDOW_RESIZABLE | SDL_WINDOW_HIGH_PIXEL_DENSITY);
    window = SDL_CreateWindow("Fukuruma", headless ? FK_HEADLESS_W : 1280, headless ? FK_HEADLESS_H : 720, flags);
    if (window) context = SDL_GL_CreateContext(window);
    if (!context) {
        fk_log("cannot create an OpenGL context: %s", SDL_GetError());
        fk_platform_close();
        return false;
    }
    SDL_GL_SetSwapInterval(headless ? 0 : 1);
    return true;
}

void fk_platform_close(void) {
    if (context) SDL_GL_DestroyContext(context);
    if (window) SDL_DestroyWindow(window);
    context = NULL;
    window = NULL;
    SDL_QuitSubSystem(SDL_INIT_GAMEPAD | SDL_INIT_VIDEO);
}

void fk_platform_size(int *w, int *h) { SDL_GetWindowSizeInPixels(window, w, h); }
void fk_platform_swap(void) { SDL_GL_SwapWindow(window); }
fk_proc fk_platform_gl_proc(const char *name) { return (fk_proc)SDL_GL_GetProcAddress(name); }
bool fk_platform_gl_extension(const char *name) { return SDL_GL_ExtensionSupported(name); }
uint64_t fk_platform_ticks_ns(void) { return SDL_GetTicksNS(); }

void *fk_platform_read_file(const char *path, size_t *size) { return SDL_LoadFile(path, size); }
void fk_platform_free(void *p) { SDL_free(p); }
bool fk_platform_write_file(const char *path, const void *data, size_t size) { return SDL_SaveFile(path, data, size); }
bool fk_platform_make_dir(const char *path) { return SDL_CreateDirectory(path); }

static float *convert(const SDL_AudioSpec *src, const void *data, int len, int rate, int *frames) {
    SDL_AudioSpec dst = {SDL_AUDIO_F32, src->channels, rate};
    Uint8 *out = NULL;
    int out_len = 0;
    if (!SDL_ConvertAudioSamples(src, data, len, &dst, &out, &out_len)) return NULL;
    *frames = out_len / (int)(sizeof(float) * (size_t)src->channels);
    return (float *)out;
}

float *fk_platform_wav(const void *data, size_t size, int rate, int *channels, int *frames) {
    SDL_AudioSpec spec;
    Uint8 *pcm = NULL;
    Uint32 len = 0;
    if (!SDL_LoadWAV_IO(SDL_IOFromConstMem(data, size), true, &spec, &pcm, &len)) return NULL;
    *channels = spec.channels;
    float *out = convert(&spec, pcm, (int)len, rate, frames);
    SDL_free(pcm);
    return out;
}

float *fk_platform_resample(const float *in, int frames, int channels, int rate_in, int rate_out, int *out_frames) {
    SDL_AudioSpec src = {SDL_AUDIO_F32, channels, rate_in};
    return convert(&src, in, frames * channels * (int)sizeof(float), rate_out, out_frames);
}

static SDL_AudioStream *audio;
static fk_audio_fn audio_fn;

static void SDLCALL audio_callback(void *user, SDL_AudioStream *stream, int additional, int total) {
    (void)user;
    (void)total;
    float buf[1024 * 2];
    for (int frames = additional / 8; frames > 0;) {
        int n = frames < 1024 ? frames : 1024;
        audio_fn(buf, n);
        SDL_PutAudioStreamData(stream, buf, n * 8);
        frames -= n;
    }
}

bool fk_platform_audio_open(fk_audio_fn fn) {
    if (!SDL_InitSubSystem(SDL_INIT_AUDIO)) {
        fk_log("no sound: %s", SDL_GetError());
        return false;
    }
    SDL_AudioSpec spec = {SDL_AUDIO_F32, 2, 48000};
    audio_fn = fn;
    audio = SDL_OpenAudioDeviceStream(SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK, &spec, audio_callback, NULL);
    if (!audio) {
        fk_log("no sound: %s", SDL_GetError());
        SDL_QuitSubSystem(SDL_INIT_AUDIO);
        return false;
    }
    SDL_ResumeAudioStreamDevice(audio);
    return true;
}

void fk_platform_audio_close(void) {
    if (!audio) return;
    SDL_DestroyAudioStream(audio);
    audio = NULL;
    SDL_QuitSubSystem(SDL_INIT_AUDIO);
}

void fk_platform_audio_lock(void) {
    if (audio) SDL_LockAudioStream(audio); /* SDL holds the same lock while it calls audio_callback */
}

void fk_platform_audio_unlock(void) {
    if (audio) SDL_UnlockAudioStream(audio);
}

bool fk_platform_file_info(const char *path, int64_t *mtime, uint64_t *size) {
    SDL_PathInfo info;
    if (!SDL_GetPathInfo(path, &info) || info.type != SDL_PATHTYPE_FILE) return false;
    *mtime = info.modify_time;
    *size = info.size;
    return true;
}

typedef struct {
    const char *suffix;
    fk_file_fn fn;
    void *user;
} find_ctx;

static SDL_EnumerationResult find_cb(void *user, const char *dir, const char *name) {
    find_ctx *ctx = user;
    char *path = NULL;
    SDL_asprintf(&path, "%s%s", dir, name);
    SDL_PathInfo info;
    if (path && SDL_GetPathInfo(path, &info)) {
        size_t n = strlen(name), s = strlen(ctx->suffix);
        if (info.type == SDL_PATHTYPE_DIRECTORY) SDL_EnumerateDirectory(path, find_cb, ctx);
        else if (n >= s && strcmp(name + n - s, ctx->suffix) == 0) ctx->fn(path, ctx->user);
    }
    SDL_free(path);
    return SDL_ENUM_CONTINUE;
}

void fk_platform_find_files(const char *dir, const char *suffix, fk_file_fn fn, void *user) {
    find_ctx ctx = {suffix, fn, user};
    SDL_EnumerateDirectory(dir, find_cb, &ctx);
}

void fk_platform_message(const char *title, const char *text) {
    SDL_ShowSimpleMessageBox(SDL_MESSAGEBOX_ERROR, title, text, window);
}

#ifdef __EMSCRIPTEN__
/* Browsers grant pointer lock only inside a click or key handler, and SDL asks once, from the frame. While the game wants
   the mouse, a click on the canvas asks again from inside the click. */
EM_JS(void, web_want_lock, (int on), {
    const c = Module['canvas'];
    if (!c) return;
    if (!c.fkLock) {
        c.fkLock = true;
        c.addEventListener('mousedown', () => {
            if (c.fkWant && document.pointerLockElement !== c) c.requestPointerLock();
        });
    }
    c.fkWant = !!on;
});
#endif

void fk_platform_capture_mouse(bool on) {
    if (window) SDL_SetWindowRelativeMouseMode(window, on);
#ifdef __EMSCRIPTEN__
    web_want_lock(on);
#endif
}

void *fk_platform_thread_start(fk_thread_fn fn, void *arg, const char *name) {
#ifdef __EMSCRIPTEN__
    (void)fn, (void)arg, (void)name;
    return NULL; /* no threads: GitHub Pages cannot send the headers WebAssembly threads need */
#else
    return SDL_CreateThread(fn, name, arg);
#endif
}

void fk_platform_thread_join(void *thread) { SDL_WaitThread(thread, NULL); }

int fk_platform_cpus(void) {
#ifdef __EMSCRIPTEN__
    return 1;
#else
    return SDL_GetNumLogicalCPUCores();
#endif
}

void *fk_platform_mutex(void) { return SDL_CreateMutex(); }
void fk_platform_mutex_free(void *m) { SDL_DestroyMutex(m); }
void fk_platform_lock(void *m) { SDL_LockMutex(m); }
void fk_platform_unlock(void *m) { SDL_UnlockMutex(m); }
void *fk_platform_cond(void) { return SDL_CreateCondition(); }
void fk_platform_cond_free(void *c) { SDL_DestroyCondition(c); }
void fk_platform_cond_wait(void *c, void *m) { SDL_WaitCondition(c, m); }
void fk_platform_cond_wake_all(void *c) { SDL_BroadcastCondition(c); }

const char *fk_platform_pref_path(void) {
    static char *path;
    if (!path) path = SDL_GetPrefPath("fukuruma", "fukuruma");
    return path;
}

#ifdef __EMSCRIPTEN__
bool fk_platform_web(void) { return true; }
EM_JS(bool, fk_platform_phone, (void), { return !!(window.matchMedia && window.matchMedia('(pointer: coarse)').matches); });
/* Several saves in one frame become one write to IndexedDB. */
EM_JS(void, fk_platform_storage_sync, (void), {
    if (Module.fkSyncQueued) return;
    Module.fkSyncQueued = true;
    setTimeout(function() {
        Module.fkSyncQueued = false;
        FS.syncfs(false, function(err) { if (err) console.warn('storage sync failed', err); });
    }, 0);
});
#else
bool fk_platform_web(void) { return false; }
bool fk_platform_phone(void) { return false; }
void fk_platform_storage_sync(void) {}
#endif

#ifdef __EMSCRIPTEN__
EM_JS(void, fk_platform_report, (const char *status, const char *message), {
    window.fukurumaResult = {status : UTF8ToString(status), message : UTF8ToString(message)};
});
#else
void fk_platform_report(const char *status, const char *message) {
    (void)status;
    (void)message;
}
#endif
