#include <iostream>
#include <fstream>
#include <vector>
#include <chrono>
#include <string>
#include <iomanip>
#include <cuda_runtime.h>

__global__ void matMulCudaKernel(const int* A, const int* B, int* C, int N) {
    int row = blockIdx.y * blockDim.y + threadIdx.y;
    int col = blockIdx.x * blockDim.x + threadIdx.x;

    if (row < N && col < N) {
        int s = 0;
        for (int k = 0; k < N; ++k) {
            s += A[row * N + k] * B[k * N + col];
        }
        C[row * N + col] = s;
    }
}

class Matrix {
    int _size = 0;
    std::vector<std::vector<int>> _data;

public:
    static inline int _block_x = 16;
    static inline int _block_y = 16;

    Matrix() = default;
    Matrix(int size): _size(size), _data(size, std::vector<int>(size, 0)) {}

    static void setBlockSize(int bx, int by) {
        _block_x = bx;
        _block_y = by;
    }

    std::vector<int>& operator[](int i) {
        return _data[i];
    }

    const std::vector<int>& operator[](int i) const {
        return _data[i];
    }

    int size() const {
        return _size;
    }

    Matrix operator*(const Matrix& other) const {
        if (_size != other._size) {
            std::cout << "Need the same size\n";
            return Matrix();
        }
        Matrix prod(_size);

        size_t total = static_cast<size_t>(_size) * _size;
        size_t bytes = total * sizeof(int);

        std::vector<int> h_A(total);
        std::vector<int> h_B(total);
        std::vector<int> h_C(total, 0);

        for (int i = 0; i < _size; ++i) {
            for (int j = 0; j < _size; ++j) {
                h_A[static_cast<size_t>(i) * _size + j] = _data[i][j];
                h_B[static_cast<size_t>(i) * _size + j] = other._data[i][j];
            }
        }

        int* d_A = nullptr;
        int* d_B = nullptr;
        int* d_C = nullptr;

        cudaMalloc(&d_A, bytes);
        cudaMalloc(&d_B, bytes);
        cudaMalloc(&d_C, bytes);

        cudaMemcpy(d_A, h_A.data(), bytes, cudaMemcpyHostToDevice);
        cudaMemcpy(d_B, h_B.data(), bytes, cudaMemcpyHostToDevice);

        dim3 blockDim(_block_x, _block_y);
        dim3 gridDim((_size + blockDim.x - 1) / blockDim.x,
                     (_size + blockDim.y - 1) / blockDim.y);

        matMulCudaKernel<<<gridDim, blockDim>>>(d_A, d_B, d_C, _size);
        cudaDeviceSynchronize();

        cudaMemcpy(h_C.data(), d_C, bytes, cudaMemcpyDeviceToHost);

        for (int i = 0; i < _size; ++i) {
            for (int j = 0; j < _size; ++j) {
                prod._data[i][j] = h_C[static_cast<size_t>(i) * _size + j];
            }
        }

        cudaFree(d_A);
        cudaFree(d_B);
        cudaFree(d_C);

        return prod;
    }

    bool read(std::istream& in) {
        if (!(in >> _size)) return false;
        _data.assign(_size, std::vector<int>(_size, 0));
        for (int i = 0; i < _size; ++i)
            for (int j = 0; j < _size; ++j)
                if (!(in >> _data[i][j])) return false;
        return true;
    }

    void write(std::ostream& out) const {
        out << _size << '\n';
        for (int i = 0; i < _size; ++i) {
            for (int j = 0; j < _size; ++j)
                out << _data[i][j] << ' ';
            out << '\n';
        }
    }

    bool readFromFile(const std::string& filename) {
        std::ifstream in(filename);
        if (!in.is_open()) {
            return false;
        }
        return read(in);
    }

    void writeToFile(const std::string& filename) const {
        std::ofstream out(filename);
        if (!out.is_open()) {
            std::cerr << "Cannot open file for writing: " << filename << std::endl;
            return;
        }
        write(out);
    }
};

int main(int argc, char* argv[]) {
    if (argc < 4) {
        std::cerr << "Usage: " << argv[0] << " <file_A> <file_B> <file_result> [block_x] [block_y]" << std::endl;
        return 1;
    }

    std::string fileA = argv[1];
    std::string fileB = argv[2];
    std::string fileRes = argv[3];

    int block_x = 16;
    int block_y = 16;
    if (argc >= 5) {
        try {
            block_x = std::stoi(argv[4]);
            block_y = (argc >= 6) ? std::stoi(argv[5]) : block_x;
        } catch (...) {
            std::cerr << "Invalid block size: " << argv[4] << std::endl;
            return 1;
        }
    }
    Matrix::setBlockSize(block_x, block_y);

    Matrix A, B;

    std::cout << "Reading matrices from files..." << std::endl;
    if (!A.readFromFile(fileA) || !B.readFromFile(fileB)) {
        std::cerr << "Error reading matrices. Check file format." << std::endl;
        return 1;
    }

    if (A.size() != B.size()) {
        std::cerr << "Matrix sizes mismatch!" << std::endl;
        return 1;
    }

    int N = A.size();
    std::cout << "Matrix size: " << N << "x" << N << std::endl;
    std::cout << "Block size: " << block_x << "x" << block_y << std::endl;

    auto start = std::chrono::high_resolution_clock::now();

    Matrix C = A * B;

    auto end = std::chrono::high_resolution_clock::now();
    std::chrono::duration<double> duration = end - start;

    std::cout << "Multiplication time: " << std::fixed << std::setprecision(4) << duration.count() << " seconds" << std::endl;

    C.writeToFile(fileRes);
    std::cout << "Result written to " << fileRes << std::endl;

    std::cout << "RESULT_CSV:" << N << "," << block_x << "x" << block_y << "," << duration.count() << std::endl;

    return 0;
}