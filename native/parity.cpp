#include "model.hpp"
#include <fstream>
#include <iostream>
#include <string>

int main(int argc, char** argv) try {
    if (argc != 2) return 2;
    std::ifstream input(argv[1]);
    std::int64_t state = 101;
    for (int i=0; i<4096; ++i) {
        genesis::Cell cell{};
        int sun{}, rain{}, temperature{}, drought{}, request{}, stock{}, seeds{}, withdrawn{};
        std::int64_t expected{};
        if (!(input >> expected >> cell.capacity >> cell.biomass >> cell.seeds >> sun >> rain
            >> temperature >> drought >> request >> stock >> seeds >> withdrawn)) return 3;
        if (drought!=0 && drought!=1) return 4;
        state = genesis::advance(state);
        cell.grow(sun,rain,temperature,drought!=0);
        const int received = cell.take(request);
        if (state!=expected || stock!=cell.biomass || seeds!=cell.seeds || received!=withdrawn) {
            std::cerr << "Mismatch at row " << i << '\n';
            return 5;
        }
    }
    std::string extra;
    if (input >> extra) return 6;
    std::cout << "4096 matching RNG, growth, seed and withdrawal records\n";
    return 0;
} catch (const std::exception& error) {
    std::cerr << error.what() << '\n';
    return 7;
}
