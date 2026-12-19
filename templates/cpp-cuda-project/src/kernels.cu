#include "kernels.cuh"

namespace inference {

__global__ void fused_axpy_relu_kernel(int n, float alpha, const float* __restrict__ x,
                                       float* __restrict__ y) {
  const int idx = static_cast<int>(blockIdx.x * blockDim.x + threadIdx.x);
  if (idx < n) {
    const float val = alpha * x[idx] + y[idx];
    y[idx] = val > 0.0f ? val : 0.0f;
  }
}

void launch_fused_axpy_relu(int n, float alpha, const float* d_x, float* d_y, cudaStream_t stream) {
  constexpr int kBlockSize = 256;
  const int grid_size = (n + kBlockSize - 1) / kBlockSize;
  fused_axpy_relu_kernel<<<grid_size, kBlockSize, 0, stream>>>(n, alpha, d_x, d_y);
  CUDA_CHECK(cudaGetLastError());
}

}  // namespace inference
