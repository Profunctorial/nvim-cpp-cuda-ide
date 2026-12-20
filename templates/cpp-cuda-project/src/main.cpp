#include "kernels.cuh"

#include <cstdio>

int main() {
    int device_count = 0;
    CUDA_CHECK(cudaGetDeviceCount(&device_count));
    std::printf("__PROJECT_NAME__: %d CUDA device(s) detected\n", device_count);
    return 0;
}
