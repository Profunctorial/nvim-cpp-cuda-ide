#pragma once

#include <cuda_runtime.h>

#include <cstdio>
#include <cstdlib>

#define CUDA_CHECK(call)                                                                                               \
    do {                                                                                                               \
        const cudaError_t err = (call);                                                                                \
        if (err != cudaSuccess) {                                                                                      \
            std::fprintf(stderr, "CUDA error at %s:%d: %s\n", __FILE__, __LINE__, cudaGetErrorString(err));            \
            std::exit(EXIT_FAILURE);                                                                                   \
        }                                                                                                              \
    } while (0)

namespace inference {

// Launches fused y[i] = max(0.0f, alpha * x[i] + y[i]) on the GPU.
void launch_fused_axpy_relu(int n, float alpha, const float* d_x, float* d_y, cudaStream_t stream = nullptr);

} // namespace inference
