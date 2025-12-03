# =============================================================================
# Makefile for SC Trade Master
# Compiles Rust library + C++ sources, mirrors src/ hierarchy in build/
# =============================================================================

# Directories
RUST_DIR     := Rust
CPP_SRC_DIR  := C++/src
CPP_INC_DIR  := C++/include
CPP_BUILD    := C++/build

# Build mode: debug (default) or release
BUILD_MODE   ?= debug

# Output directories
OUT_DIR      := build/$(BUILD_MODE)

# Rust library (staticlib)
RUST_LIB     := $(RUST_DIR)/target/release/libcalc.a

# C++ compiler settings
CXX          := clang++
CXXFLAGS_BASE := -std=c++17 -I$(CPP_INC_DIR)
CXXFLAGS_DEBUG := $(CXXFLAGS_BASE) -Wall -Wextra -g -O0
CXXFLAGS_RELEASE := $(CXXFLAGS_BASE) -O3

# Select flags based on build mode
ifeq ($(BUILD_MODE),release)
    CXXFLAGS := $(CXXFLAGS_RELEASE)
else
    CXXFLAGS := $(CXXFLAGS_DEBUG)
endif

LDFLAGS      := -L$(RUST_DIR)/target/release -lcalc

# macOS needs these frameworks/libs when linking Rust static libs
UNAME_S := $(shell uname -s)
ifeq ($(UNAME_S),Darwin)
    LDFLAGS += -framework Security -framework CoreFoundation -liconv
endif

# Final executable
TARGET       := $(OUT_DIR)/main

# Find all .cpp files recursively in C++/src
CPP_SRCS     := $(shell find $(CPP_SRC_DIR) -name '*.cpp')

# Generate corresponding .o paths in C++/build, preserving hierarchy
# e.g. C++/src/main/main.cpp -> C++/build/main/main.o
CPP_OBJS     := $(patsubst $(CPP_SRC_DIR)/%.cpp,$(CPP_BUILD)/%.o,$(CPP_SRCS))

# =============================================================================
# Targets
# =============================================================================

.PHONY: all debug release clean rust cpp run

# Default target: debug build
all: debug

# Debug build
debug:
	@$(MAKE) BUILD_MODE=debug build

# Release build
release:
	@$(MAKE) BUILD_MODE=release build

# Internal build target
build: rust cpp $(TARGET)

# -----------------------------------------------------------------------------
# Rust: build static library with cargo
# -----------------------------------------------------------------------------
rust:
	@echo "==> Building Rust static library..."
	cd $(RUST_DIR) && cargo build --release

$(RUST_LIB): rust

# -----------------------------------------------------------------------------
# C++: compile each .cpp to .o, mirroring folder structure
# -----------------------------------------------------------------------------
# Pattern rule: C++/build/%.o from C++/src/%.cpp
$(CPP_BUILD)/%.o: $(CPP_SRC_DIR)/%.cpp | $(RUST_LIB)
	@mkdir -p $(dir $@)
	$(CXX) $(CXXFLAGS) -c $< -o $@

cpp: $(CPP_OBJS)

# -----------------------------------------------------------------------------
# Link all object files + Rust lib into final executable
# -----------------------------------------------------------------------------
$(TARGET): $(CPP_OBJS) $(RUST_LIB)
	@mkdir -p $(dir $@)
	$(CXX) $(CXXFLAGS) $(CPP_OBJS) $(RUST_LIB) $(LDFLAGS) -o $@
	@echo "==> Built $(BUILD_MODE) executable: $@"

# -----------------------------------------------------------------------------
# Run the executable
# -----------------------------------------------------------------------------
run: $(TARGET)
	./$(TARGET)

# -----------------------------------------------------------------------------
# Clean build artifacts
# -----------------------------------------------------------------------------
clean:
	@echo "==> Cleaning..."
	rm -rf $(CPP_BUILD)
	rm -rf build
	cd $(RUST_DIR) && cargo clean
