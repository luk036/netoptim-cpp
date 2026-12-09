set_languages("c++20")
set_version("1.2.8")

-- Termux/Android: xmake may resolve system fmt/spdlog/abseil whose include
-- dir is $PREFIX/include. Added as `-isystem`, that dir shadows libc++'s
-- C wrappers (<string.h>, <math.h>, ...). Treat external package headers as
-- normal `-I` so the compiler keeps its own libc++ search order.
if os.getenv("PREFIX") then
    set_policy("package.include_external_headers", false)
end

-- MSVC has no gcov runtime, so only add the coverage mode where it can work.
if is_plat("windows") then
    add_rules("mode.debug", "mode.release")
else
    add_rules("mode.debug", "mode.release", "mode.coverage")
end

-- Pin abseil to the version the CMake build uses. 20260526.0 includes
-- <bmi2intrin.h> directly when __BMI2__ is defined, which GCC 16 rejects
-- ("include <x86gprintrin.h> instead") on Ubuntu 26.04 x86-64-v3 runners.
add_requires("doctest", "abseil 20260107.1", "fmt", "nanobench", "spdlog")

-- ---------------------------------------------------------------------------
-- Options (mirror the CMake configuration)
-- ---------------------------------------------------------------------------
option("tests")
    set_default(true)
    set_showmenu(true)
    set_description("Build the doctest suite")

option("benchmarks")
    set_default(false)
    set_showmenu(true)
    set_description("Build the nanobench micro-benchmarks")

option("native")
    set_default(false)
    set_showmenu(true)
    set_description("Tune release builds for the host CPU")

-- Coverage is gcov-based (GCC/Clang). MSVC has no gcov runtime, so warn instead
-- of silently pretending the build is instrumented.
if is_mode("coverage") and is_plat("windows") then
    print("warning: coverage mode requires GCC/Clang (gcov); MSVC builds will not be instrumented")
end

-- xmake scopes root-level target settings to the most recent option(), so the
-- settings shared by every target live here and are applied inside each target.
function project_settings()
    add_includedirs("include", "../digraphx-cpp/include", "../ellalgo-cpp/include",
                    "../py2cpp/include", "../xnetwork-cpp/include")

    if is_mode("release") then
        set_optimize("fastest")
    end

    -- Host-native tuning is opt-in: it makes binaries non-portable and builds
    -- non-reproducible, so it is off by default.
    if is_plat("linux") or is_plat("macosx") then
        set_warnings("all", "error")
        -- Termux/Android ships its libc++ headers under $PREFIX
        local prefix = os.getenv("PREFIX")
        if prefix then
            add_cxflags("-Wno-unused-command-line-argument", {force = true})
            add_sysincludedirs(prefix .. "/include/c++/v1", {public = true})
        end
        if is_mode("release") and has_config("native") then
            add_cxflags("-march=native", "-mtune=native", {force = true})
        end
    elseif is_plat("windows") then
        add_cxflags("/EHsc /utf-8 /W4 /WX /wd4702", {force = true})
        add_defines("_SILENCE_EXPERIMENTAL_COROUTINE_DEPRECATION_WARNINGS")
        if is_mode("release") and has_config("native") then
            add_cxflags("/arch:AVX2", {force = true})
        end
    end
end

-- ---------------------------------------------------------------------------
-- Library target (header-only)
-- ---------------------------------------------------------------------------
target("NetOptim")
    set_kind("headeronly")
    add_headerfiles("include/(netoptim/**.hpp)")
    add_includedirs("include", {public = true})
    add_rules("utils.install.cmake_importfiles")
    project_settings()

-- ellalgo-cpp cutting-plane driver lives there
local ellalgo_dir = path.join(os.projectdir(), "../ellalgo-cpp")
local ellalgo_inc = path.join(ellalgo_dir, "include")

target("EllAlgo")
    set_kind("static")
    add_includedirs(ellalgo_inc, {public = true})
    add_files(path.join(ellalgo_dir, "source/*.cpp"))
    add_packages("fmt", "spdlog")
    set_group("Dependencies")
    project_settings()

-- ---------------------------------------------------------------------------
-- Tests
-- ---------------------------------------------------------------------------
if has_config("tests") then
    target("test_netoptim")
        set_kind("binary")
        add_deps("NetOptim", "EllAlgo")
        add_files("test/source/*.cpp")
        add_packages("doctest")
        add_packages("abseil", {linkpath = true})
        add_tests("default")
        project_settings()
end

-- ---------------------------------------------------------------------------
-- Benchmarks: one target per benchmark/source/*.cpp, matching the CMake glob
-- ---------------------------------------------------------------------------
if has_config("benchmarks") then
    for _, bench_file in ipairs(os.files("benchmark/source/*.cpp")) do
        local bench_name = path.basename(bench_file)
        target(bench_name)
            set_kind("binary")
            add_deps("EllAlgo")
            add_files(bench_file)
            add_packages("nanobench", "fmt")
            add_packages("abseil", {linkpath = true})
            project_settings()
    end
end
