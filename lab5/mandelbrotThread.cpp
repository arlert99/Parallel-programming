#include <algorithm>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <thread>

#include "CycleTimer.h"

typedef struct {
    float x0, x1;
    float y0, y1;
    unsigned int width;
    unsigned int height;
    int maxIterations;
    int* output;
    int threadId;
    int numThreads;
} WorkerArgs;

extern void mandelbrotSerial(
    float x0, float y0, float x1, float y1,
    int width, int height,
    int startRow, int numRows,
    int maxIterations,
    int output[]);

void workerThreadStart(WorkerArgs * const args) {
    double tStart = CycleTimer::currentSeconds();

    int height = static_cast<int>(args->height);
    int tid = args->threadId;
    int nthreads = args->numThreads;

    const char* mode = std::getenv("MODE");
    bool isTwo = (mode != nullptr && std::strcmp(mode, "two") == 0);
    bool isBlock = (mode != nullptr && std::strcmp(mode, "block") == 0);

    if (isTwo) {
        // Пункт 1: 2 потока — верхняя и нижняя половина изображения
        int mid = height / 2;
        int startRow = (tid == 0) ? 0 : mid;
        int numRows = (tid == 0) ? mid : (height - mid);

        if (numRows > 0) {
            mandelbrotSerial(
                args->x0, args->y0, args->x1, args->y1,
                args->width, args->height,
                startRow, numRows,
                args->maxIterations,
                args->output);
        }
    } else if (isBlock) {
        // Пункт 2: блочное разбиение на numThreads потоков
        int baseRows = height / nthreads;
        int rem = height % nthreads;
        int startRow = tid * baseRows + std::min(tid, rem);
        int numRows = baseRows + (tid < rem ? 1 : 0);

        if (numRows > 0) {
            mandelbrotSerial(
                args->x0, args->y0, args->x1, args->y1,
                args->width, args->height,
                startRow, numRows,
                args->maxIterations,
                args->output);
        }
    } else {
        // Пункт 4: единое циклическое правило (round-robin) без синхронизации
        for (int row = tid; row < height; row += nthreads) {
            mandelbrotSerial(
                args->x0, args->y0, args->x1, args->y1,
                args->width, args->height,
                row, 1,
                args->maxIterations,
                args->output);
        }
    }

    double tEnd = CycleTimer::currentSeconds();
    std::printf("  [thread %d] elapsed: %.3f ms\n", tid, (tEnd - tStart) * 1000.0);
}

void mandelbrotThread(
    int numThreads,
    float x0, float y0, float x1, float y1,
    int width, int height,
    int maxIterations, int output[])
{
    static constexpr int MAX_THREADS = 32;

    if (numThreads < 1 || numThreads > MAX_THREADS) {
        std::fprintf(stderr, "Error: numThreads must be in [1..%d]\n", MAX_THREADS);
        std::exit(1);
    }

    std::thread workers[MAX_THREADS];
    WorkerArgs args[MAX_THREADS];

    for (int i = 0; i < numThreads; ++i) {
        args[i].x0 = x0;
        args[i].y0 = y0;
        args[i].x1 = x1;
        args[i].y1 = y1;
        args[i].width = width;
        args[i].height = height;
        args[i].maxIterations = maxIterations;
        args[i].numThreads = numThreads;
        args[i].output = output;
        args[i].threadId = i;
    }

    for (int i = 1; i < numThreads; ++i) {
        workers[i] = std::thread(workerThreadStart, &args[i]);
    }

    workerThreadStart(&args[0]);

    for (int i = 1; i < numThreads; ++i) {
        workers[i].join();
    }
}