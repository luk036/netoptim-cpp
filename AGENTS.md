# AGENTS.md - Agent Coding Guidelines for netoptim-cpp

This file provides context and coding guidelines for AI agents working in this repository.

## Project Overview

- **Name**: NetOptim (Network Optimization)
- **Type**: Header-only C++ library for network optimization algorithms
- **Language**: C++20
- **Build System**: CMake (ModernCppStarter template) and xmake
- **Test Framework**: doctest
- **Version**: 1.2.7

## Directory Structure

```
netoptim-cpp/
├── include/netoptim/     # Public headers (.hpp)
├── test/source/          # Test files (.cpp)
├── benchmark/source/     # nanobench benchmarks
├── .github/workflows/    # CI configurations
├── CMakeLists.txt        # Root build file
├── xmake.lua             # xmake build file
└── AGENTS.md             # This file
```

## Build Commands

### Full Build with xmake

`xmake.lua` mirrors the CMake targets. Its options are `--tests` (default on),
`--benchmarks` (default off) and `--native` (default off).

```bash
xmake f -m release -y                  # configure
xmake -y                              # build the test suite
xmake test -v                         # run the doctest suite
xmake f -m release -y --benchmarks=y  # build every benchmark/source/*.cpp
xmake install -o staging              # install headers + CMake package files
```

`--native=y` enables `-march=native` / `/arch:AVX2` for release builds; it stays
off by default so that artifacts are portable.

### Full Build (all targets)

```bash
cmake -B build
cmake --build build
```

### Build and Run Tests

```bash
cmake -B build
cmake --build build
ctest --test-dir build --output-on-failure

# Or run executable directly:
./build/NetOptimTests
```

### Run a Single Test

The test executable supports doctest's test case filtering. Use the `-tc` option:

```bash
./build/NetOptimTests -tc="Test Negative Cycle"
```

Or with wildcards:

```bash
./build/NetOptimTests -tc="Test *"
```

### Build with Code Coverage

```bash
cmake -B build -DNETOPTIM_ENABLE_COVERAGE=1
cmake --build build
```

### Build Documentation

```bash
cmake -B build -DNETOPTIM_BUILD_DOCS=ON
cmake --build build --target GenerateDocs
# View: open build/doxygen/html/index.html
```

### Enable Sanitizers

No CMake option; pass the flags yourself, e.g.
`-DCMAKE_CXX_FLAGS="-fsanitize=address,undefined" -DCMAKE_EXE_LINKER_FLAGS="-fsanitize=address,undefined"`.

### Enable Static Analyzers

Configure CMake with `-DNETOPTIM_ENABLE_CLANG_TIDY=ON` and build the `clang-tidy` target.

## Code Style Guidelines

### Formatting (clang-format)

Configuration: `.clang-format` (Google-based)

```bash
# Check formatting
cmake --build build --target format

# Apply formatting
cmake --build build --target fix-format
```

Key settings:
- **BasedOnStyle**: Google
- **ColumnLimit**: 100
- **IndentWidth**: 4
- **AccessModifierOffset**: -2
- **BreakBeforeBraces**: Attach
- **NamespaceIndentation**: All

### Naming Conventions

- **Classes**: `CamelCase` (e.g., `NegCycleFinder`)
- **Functions**: `snake_case` (e.g., `find_neg_cycle`)
- **Variables**: `snake_case` (e.g., `dist`, `gra`, `utx`)
- **Member variables**: Leading underscore (e.g., `_pred`, `_digraph`)
- **Constants**: `kCamelCase` (e.g., `kMaxIterations`)
- **Templates**: `CamelCase` (e.g., `DiGraph`, `Num`)

### File Organization

1. License header (if applicable)
2. `#pragma once` or include guard
3. Doxygen `@file` and `@brief` documentation
4. Includes (grouped, alphabetically within groups)
5. Forward declarations
6. Class/function definitions

### Include Order (per `.clang-format`)

1. Main header (对应的 .hpp for .cpp files)
2. C++ standard library (`<...>`)
3. External libraries (`<...>`)
4. Internal headers (`"..."`)

Example:
```cpp
// test/source/test_neg_cycle.cpp
#include <doctest/doctest.h>

#include <array>
#include <unordered_map>
#include <vector>

#include <netoptim/neg_cycle.hpp>
#include <xnetwork/classes/digraphs.hpp>
#include <xnetwork/generators/testcases.hpp>
```

### Type Conventions

- Use `auto` for return types when clear from context
- Prefer `std::optional` over sentinel values
- Use `std::pair` or structured bindings for multiple returns
- Template parameters: descriptive names (`Graph`, `Mapping`, `Fn`)

### Error Handling

- Use `assert()` for invariants and internal consistency checks
- Use exceptions for exceptional conditions (not for flow control)
- Document exceptions in Doxygen with `@throws`

### Comments

- Use Doxygen for public API documentation
- Include `@param`, `@return`, `@tparam` tags
- Keep implementation comments concise
- Use `// TODO:` for noted improvements

### Testing

- Use doctest framework
- TEST_CASE macro for test cases
- CHECK/REQUIRE for assertions
- Comment each test case with purpose

Example:
```cpp
TEST_CASE("Test Negative Cycle") {
    auto weights = std::array<int, 5>{-5, 1, 1, 1, 1};
    auto gra = create_test_case1(weights);
    const auto hasNeg = do_case(gra);
    CHECK(hasNeg);
}
```

## Dependencies

Managed via CPM.cmake:
- **doctest**: Testing framework
- **Format.cmake**: Code formatting tools
- **PackageProject.cmake**: Installable target creation
- **xnetwork**: Graph library dependency

## GitHub Actions CI

Workflows in `.github/workflows/`:
- `ci.yml` - matrix build/test (Ubuntu/macOS/Windows), coverage, clang-format check
- `install.yml` - installation + consumer verification
- `documentation.yaml` - Doxygen generation

## Important Notes

1. **Header-only library**: No compilation for the main library; tests compile against it
2. **In-source builds prohibited**: Must use out-of-source build directory
3. **Windows-specific**: Uses `/permissive-` for standards conformance
4. **Modern C++20 features**: Coroutines supported via `/await` on MSVC