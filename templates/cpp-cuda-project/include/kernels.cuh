#pragma once

#include <cuda_runtime.h>

#include <cstdio>
#include <cstdlib>

#define CUDA_CHECK(call)                                                                                               \
    do {                                                                                                               \
        const cudaError_t cuda_err = (call);                                                                           \
        if (cuda_err != cudaSuccess) {                                                                                 \
            std::fprintf(stderr, "CUDA error at %s:%d: %s\n", __FILE__, __LINE__, cudaGetErrorString(cuda_err));       \
            std::abort();                                                                                              \
        }                                                                                                              \
    } while (0)
