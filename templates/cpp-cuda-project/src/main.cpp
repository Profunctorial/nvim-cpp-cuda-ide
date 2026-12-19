#include "kernels.cuh"

#include <cmath>
#include <cstdio>
#include <numeric>
#include <vector>

int main() {
    constexpr int kNumElements = 4096;
    constexpr float kAlpha = 2.5f;

    std::vector<float> h_x(kNumElements, 2.0f);
    std::vector<float> h_y(kNumElements, -1.0f);

    float* d_x = nullptr;
    float* d_y = nullptr;
    const size_t bytes = static_cast<size_t>(kNumElements) * sizeof(float);

    CUDA_CHECK(cudaMalloc(&d_x, bytes));
    CUDA_CHECK(cudaMalloc(&d_y, bytes));
    CUDA_CHECK(cudaMemcpy(d_x, h_x.data(), bytes, cudaMemcpyHostToDevice));
    CUDA_CHECK(cudaMemcpy(d_y, h_y.data(), bytes, cudaMemcpyHostToDevice));

    inference::launch_fused_axpy_relu(kNumElements, kAlpha, d_x, d_y);
    CUDA_CHECK(cudaDeviceSynchronize());

    CUDA_CHECK(cudaMemcpy(h_y.data(), d_y, bytes, cudaMemcpyDeviceToHost));
    CUDA_CHECK(cudaFree(d_x));
    CUDA_CHECK(cudaFree(d_y));

    constexpr float kExpected = 4.0f; // max(0, 2.5 * 2.0 + (-1.0)) = 4.0
    const float max_err = std::accumulate(
        h_y.begin(), h_y.end(), 0.0f, [](float acc, float val) { return std::fmax(acc, std::fabs(val - kExpected)); });

    std::printf("__PROJECT_NAME__: N=%d, y[0]=%.2f, max_err=%.6f\n", kNumElements, h_y[0], max_err);
    return max_err < 1e-5f ? 0 : 1;
}
