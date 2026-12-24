-- High-signal C++20 & CUDA AI Inference LuaSnip snippets
local ls = require 'luasnip'
local s = ls.snippet
local t = ls.text_node
local i = ls.insert_node
local fmt = require('luasnip.extras.fmt').fmt

local cuda_snippets = {
  s(
    { trig = 'kernel', dscr = 'CUDA __global__ kernel with grid-stride loop' },
    fmt(
      [[
__global__ void {}(float* __restrict__ out, const float* __restrict__ in, int n) {{
    const int idx = blockIdx.x * blockDim.x + threadIdx.x;
    const int stride = blockDim.x * gridDim.x;
    for (int i = idx; i < n; i += stride) {{
        {}
    }}
}}
]],
      { i(1, 'my_kernel'), i(2, 'out[i] = in[i];') }
    )
  ),

  s(
    { trig = 'launch', dscr = 'CUDA kernel launch with grid/block dims & error check' },
    fmt(
      [[
constexpr int threads = {};
const int blocks = ({} + threads - 1) / threads;
{}<<<blocks, threads>>>({});
CUDA_CHECK(cudaGetLastError());
CUDA_CHECK(cudaDeviceSynchronize());
]],
      { i(1, '256'), i(2, 'n'), i(3, 'my_kernel'), i(4, 'd_out, d_in, n') }
    )
  ),

  s(
    { trig = 'cudacheck', dscr = 'Thread-safe CUDA_CHECK macro' },
    t {
      '#define CUDA_CHECK(call)                                                                                               \\',
      '    do {                                                                                                               \\',
      '        const cudaError_t cuda_err = (call);                                                                           \\',
      '        if (cuda_err != cudaSuccess) {                                                                                 \\',
      '            std::fprintf(stderr, "CUDA error at %s:%d: %s\\n", __FILE__, __LINE__, cudaGetErrorString(cuda_err));       \\',
      '            std::abort();                                                                                              \\',
      '        }                                                                                                              \\',
      '    } while (0)',
    }
  ),

  s(
    { trig = 'cudatimer', dscr = 'CUDA event GPU kernel timing block (ms)' },
    fmt(
      [[
cudaEvent_t ev_start, ev_stop;
CUDA_CHECK(cudaEventCreate(&ev_start));
CUDA_CHECK(cudaEventCreate(&ev_stop));
CUDA_CHECK(cudaEventRecord(ev_start));
{}
CUDA_CHECK(cudaEventRecord(ev_stop));
CUDA_CHECK(cudaEventSynchronize(ev_stop));
float elapsed_ms = 0.0f;
CUDA_CHECK(cudaEventElapsedTime(&elapsed_ms, ev_start, ev_stop));
std::printf("{}: %.3f ms\n", elapsed_ms);
CUDA_CHECK(cudaEventDestroy(ev_start));
CUDA_CHECK(cudaEventDestroy(ev_stop));
]],
      { i(1, '// kernel launch'), i(2, 'kernel') }
    )
  ),

  s(
    { trig = 'shm', dscr = 'CUDA __shared__ memory tile + __syncthreads()' },
    fmt(
      [[
__shared__ {} {}[{}];
{}
__syncthreads();
]],
      { i(1, 'float'), i(2, 'tile'), i(3, '256'), i(4, 'tile[threadIdx.x] = 0.0f;') }
    )
  ),
}

local cpp_snippets = {
  s(
    { trig = 'gtest', dscr = 'GoogleTest TEST(Suite, Name)' },
    fmt(
      [[
TEST({}, {}) {{
    {}
    EXPECT_EQ({}, {});
}}
]],
      { i(1, 'SuiteName'), i(2, 'TestCase'), i(3, '// arrange & act'), i(4, 'actual'), i(5, 'expected') }
    )
  ),

  s(
    { trig = 'gtestf', dscr = 'GoogleTest TEST_F(Fixture, Name)' },
    fmt(
      [[
TEST_F({}, {}) {{
    {}
    EXPECT_TRUE({});
}}
]],
      { i(1, 'FixtureName'), i(2, 'TestCase'), i(3, '// arrange & act'), i(4, 'true') }
    )
  ),

  s(
    { trig = 'bench', dscr = 'High-resolution std::chrono C++ benchmark timer' },
    fmt(
      [[
const auto t0 = std::chrono::steady_clock::now();
{}
const auto t1 = std::chrono::steady_clock::now();
const double elapsed_ms = std::chrono::duration<double, std::milli>(t1 - t0).count();
std::printf("{}: %.3f ms\n", elapsed_ms);
]],
      { i(1, '// work'), i(2, 'bench') }
    )
  ),

  s(
    { trig = 'torchop', dscr = 'PyTorch TORCH_LIBRARY custom op registration' },
    fmt(
      [[
TORCH_LIBRARY({}, m) {{
    m.def("{}({}) -> Tensor");
}}

TORCH_LIBRARY_IMPL({}, CUDA, m) {{
    m.impl("{}", &{});
}}
]],
      { i(1, 'my_ops'), i(2, 'my_kernel'), i(3, 'Tensor x'), i(4, 'my_ops'), i(5, 'my_kernel'), i(6, 'my_kernel_cuda') }
    )
  ),
}

ls.add_snippets('cuda', cuda_snippets)
ls.add_snippets('cuda', cpp_snippets)
ls.add_snippets('cpp', cpp_snippets)
ls.add_snippets('cpp', cuda_snippets)
