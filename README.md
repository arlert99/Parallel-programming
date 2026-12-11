# Курс «Параллельное программирование»

## Лабораторные работы

| № | Тема | Технология | Ссылка на отчёт |
| :---: | :--- | :---: | :--- |
| 1 | Последовательное перемножение матриц | — | [Отчёт](lab1/README.md) |
| 2 | Параллельное перемножение | OpenMP | [Отчёт](lab2/README.md) |
| 3 | Параллельное перемножение | MPI | [Отчет](lab3/README.md) |
| 4 | Параллельное перемножение | CUDA | [Отчет](lab4/README.md)|
| 5 | Генерация фрактала Мандельброта | `std::thread` | [Отчёт](lab5/README.md) |

## Структура репозитория

```
.
├── lab1/ # Последовательная версия
│ ├── main.cpp 
│ ├── generate.py 
│ ├── verify.py 
│ ├── graph.png 
│ └── README.md 
│
├── lab2/ # Параллельная версия (OpenMP)
│ ├── main.cpp 
│ ├── generate.py 
│ ├── verify.py 
│ ├── graph_time.png 
│ ├── graph_speedup.png 
│ └── README.md
│
├── lab3/ # MPI 
│ ├── main.cpp                 
│ ├── verify.py                           
│ ├── graph_time_mpi.png       
│ ├── graph_speedup_mpi.png     
│ └── README.md  
|
├── lab4/ # CUDA 
| ├── main.cu              
│ ├── verify.py                           
│ ├── graph_time_cuda.png       
│ ├── graph_speedup_cuda.png     
│ └── README.md 
│
├── lab5/ # std::thread (Mandelbrot)
│ ├── main.cpp
│ ├── mandelbrotSerial.cpp
│ ├── mandelbrotThread.cpp
│ ├── speedup_block_view1.png
│ ├── speedup_block_views.png
│ ├── speedup_rr.png
│ └── README.md
│
│── .gitignore
└── README.md 
```