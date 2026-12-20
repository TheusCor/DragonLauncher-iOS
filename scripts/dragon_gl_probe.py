"""Linux/Mesa GLES2 benchmark. No window server, Python modules or game files required."""
import ctypes as c
import os
from statistics import median
from time import perf_counter_ns, thread_time_ns

WIDTH, HEIGHT = 288, 192
COLS, ROWS = 24, 16
TILES = COLS * ROWS
PAIRS = 30
P, I, U, F, S = c.c_void_p, c.c_int, c.c_uint, c.c_float, c.c_char_p


def bind(library, name, result, *args):
    fn = getattr(library, name)
    fn.restype, fn.argtypes = result, args
    return fn


def egl_context():
    # Mesa headless display with a real offscreen framebuffer, even on CI without X11.
    os.environ.update(EGL_PLATFORM="surfaceless", LIBGL_ALWAYS_SOFTWARE="1",
                      GALLIUM_DRIVER="llvmpipe")
    egl = c.CDLL("libEGL.so.1")
    error = bind(egl, "eglGetError", U)

    def call(name, result, *types):
        fn = bind(egl, name, result, *types)

        def checked(*args):
            value = fn(*args)
            if not value:
                raise RuntimeError(f"{name} failed: EGL 0x{error():04x}")
            return value
        return checked

    none = 0x3038  # EGL_NONE

    def attrs(*values):
        return (I * (len(values) + 1))(*values, none)

    display = call("eglGetDisplay", P, P)(None)
    call("eglInitialize", U, P, P, P)(display, None, None)
    try:
        call("eglBindAPI", U, U)(0x30A0)  # EGL_OPENGL_ES_API
        config, count = P(), I()
        # Pbuffer + OpenGL ES 2, single-sample RGBA8.
        settings = attrs(0x3033, 1, 0x3040, 4, 0x3024, 8, 0x3023, 8,
                         0x3022, 8, 0x3021, 8, 0x3032, 0)
        call("eglChooseConfig", U, P, P, P, I, P)(
            display, settings, c.byref(config), 1, c.byref(count))
        if not count.value:
            raise RuntimeError("No compatible EGL GLES2 pbuffer")
        surface = call("eglCreatePbufferSurface", P, P, P, P)(
            display, config, attrs(0x3057, WIDTH, 0x3056, HEIGHT))
        context = call("eglCreateContext", P, P, P, P, P)(
            display, config, None, attrs(0x3098, 2))
        current = call("eglMakeCurrent", U, P, P, P, P)
        current(display, surface, surface, context)
        try:
            run(c.CDLL("libGLESv2.so.2"))
        finally:
            current(display, None, None, None)
    finally:
        # No current context remains. eglTerminate releases display resources.
        call("eglTerminate", U, P)(display)


def make_program(gl):
    vertex = b"""
        attribute vec2 point;
        attribute vec3 tint;
        varying lowp vec3 color;
        void main() { gl_Position=vec4(point,0.0,1.0); color=tint; }
    """
    fragment = b"""
        varying lowp vec3 color;
        void main() { gl_FragColor=vec4(color,1.0); }
    """

    def check(kind, obj, flag):
        ok = I()
        bind(gl, f"glGet{kind}iv", None, U, U, P)(obj, flag, c.byref(ok))
        if not ok.value:
            log = c.create_string_buffer(2048)
            bind(gl, f"glGet{kind}InfoLog", None, U, I, P, P)(obj, len(log), None, log)
            raise RuntimeError(log.value.decode(errors="replace"))

    program = bind(gl, "glCreateProgram", U)()
    for kind, source in ((0x8B31, vertex), (0x8B30, fragment)):
        shader = bind(gl, "glCreateShader", U, U)(kind)
        bind(gl, "glShaderSource", None, U, I, P, P)(shader, 1, c.byref(S(source)), None)
        bind(gl, "glCompileShader", None, U)(shader)
        check("Shader", shader, 0x8B81)
        bind(gl, "glAttachShader", None, U, U)(program, shader)
        bind(gl, "glDeleteShader", None, U)(shader)
    for index, name in enumerate((b"point", b"tint")):
        bind(gl, "glBindAttribLocation", None, U, U, S)(program, index, name)
    bind(gl, "glLinkProgram", None, U)(program)
    check("Program", program, 0x8B82)
    bind(gl, "glUseProgram", None, U)(program)


def upload_mosaic(gl):
    # Same triangles, colors, vertex order and buffer for both draw strategies.
    data = []
    for y in range(ROWS):
        for x in range(COLS):
            color = ((x + 1) / COLS, (y + 1) / ROWS, ((x + y) % 7 + 1) / 8)
            for dx, dy in ((1,1), (11,1), (11,11), (1,1), (11,11), (1,11)):
                data.extend((2 * (x * 12 + dx) / WIDTH - 1,
                             2 * (y * 12 + dy) / HEIGHT - 1, *color))
    vertices, vbo = (F * len(data))(*data), U()
    bind(gl, "glGenBuffers", None, I, P)(1, c.byref(vbo))
    bind(gl, "glBindBuffer", None, U, U)(0x8892, vbo)
    bind(gl, "glBufferData", None, U, c.c_ssize_t, P, U)(
        0x8892, c.sizeof(vertices), vertices, 0x88E4)
    for index, size, offset in ((0, 2, 0), (1, 3, 8)):
        bind(gl, "glEnableVertexAttribArray", None, U)(index)
        bind(gl, "glVertexAttribPointer", None, U, I, U, c.c_ubyte, I, P)(
            index, size, 0x1406, 0, 20, offset)


def run(gl):
    gl_string = bind(gl, "glGetString", S, U)
    renderer, version = (gl_string(k).decode() for k in (0x1F01, 0x1F02))
    if "llvmpipe" not in renderer.lower():
        raise RuntimeError(f"Unexpected renderer: {renderer}")
    make_program(gl)
    upload_mosaic(gl)
    bind(gl, "glViewport", None, I, I, I, I)(0, 0, WIDTH, HEIGHT)
    bind(gl, "glDisable", None, U)(0x0BD0)  # GL_DITHER
    bind(gl, "glClearColor", None, F, F, F, F)(0, 0, 0, 0)
    clear = bind(gl, "glClear", None, U)
    draw = bind(gl, "glDrawArrays", None, U, I, I)
    finish = bind(gl, "glFinish", None)
    read = bind(gl, "glReadPixels", None, I, I, I, I, U, U, P)
    error = bind(gl, "glGetError", U)

    def validate():
        code = error()
        if code:
            raise RuntimeError(f"OpenGL ES error 0x{code:04x}")

    def frame(calls):
        clear(0x4000)
        finish()  # No clear time or pending commands from the previous trial.
        count = 6 * TILES // calls
        start = perf_counter_ns()
        cpu = thread_time_ns()
        for first in range(0, 6 * TILES, count):
            draw(4, first, count)
        cpu_time = thread_time_ns() - cpu
        submitted = perf_counter_ns()
        finish()
        end = perf_counter_ns()
        validate()
        return cpu_time, submitted-start, end-submitted, end-start

    def pixels(calls):
        frame(calls)
        rgba = c.create_string_buffer(WIDTH * HEIGHT * 4)
        read(0, 0, WIDTH, HEIGHT, 0x1908, 0x1401, rgba)
        validate()
        result = rgba.raw
        if result[3::4].count(255) != TILES * 100:
            raise RuntimeError("Unexpected tile coverage")
        return result

    validate()
    reference = pixels(TILES)
    if pixels(1) != reference:
        raise RuntimeError("Batched pixels differ")
    trials = {TILES: [], 1: []}
    for i in range(6 + PAIRS):
        for calls in ((TILES, 1) if i % 2 == 0 else (1, TILES)):
            times = frame(calls)
            if i >= 6:
                trials[calls].append(times)
    if pixels(TILES) != reference or pixels(1) != reference:
        raise RuntimeError("Pixel mismatch after timed trials")

    print("## Laboratório OpenGL ES · submissão e espera\n")
    print(f"Renderer `{renderer}` · `{version}`.\n")
    print(f"Mosaico de {TILES} peças em {WIDTH} × {HEIGHT}. Os dois caminhos produziram "
          f"os mesmos {WIDTH * HEIGHT} pixels RGBA antes e depois dos ensaios. "
          f"Medianas em ms de {PAIRS} pares alternados após 6 de aquecimento.\n")
    print("| Chamadas por quadro | CPU da thread na submissão | Tempo de submissão | Espera glFinish | Total |")
    print("| ---: | ---: | ---: | ---: | ---: |")
    for calls, samples in trials.items():
        medians = [median(column) / 1_000_000 for column in zip(*samples)]
        print(f"| {calls} | " + " | ".join(f"{v:.4f}" for v in medians) + " |")
    print("\nO tempo de submissão inclui Python e ctypes. A espera inclui o trabalho "
          "pendente no rasterizador por software. A limpeza e a leitura dos pixels "
          "ficam fora das medições. Este ensaio Linux não mede Metal, Minecraft ou o iPhone.")


if __name__ == "__main__":
    egl_context()
