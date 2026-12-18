#pragma once
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <stdexcept>

namespace genesis {
constexpr std::int64_t advance(std::int64_t state) {
    if (state < 1 || state >= 2147483647) throw std::invalid_argument("stream");
    return (48271 * state) % 2147483647;
}
struct Cell {
    int capacity;
    int biomass;
    int seeds;
    int take(int request) {
        if (request < 1 || request > 100000) throw std::invalid_argument("request");
        const int actual = std::min(request, biomass);
        biomass -= actual;
        return actual;
    }
    void grow(int sun, int rain, int temperature, bool drought) {
        if (capacity < 0 || capacity > 100000 || biomass < 0 || biomass > capacity ||
            seeds < 0 || seeds > 300 || temperature < -1000 || temperature > 1000 ||
            sun < 0 || sun > 1000 || rain < 0 || rain > 100) throw std::invalid_argument("cell");
        if (biomass >= capacity) return;
        const double thermal = std::clamp(1.0-std::abs(temperature-220)/350.0,0.0,1.0);
        const double factor = sun*.001*thermal*(drought ? .12 : .55+rain*.0045);
        const int sprout = biomass==0 ? std::min(seeds,static_cast<int>(std::ceil(15*factor))) : 0;
        const double growth = .035*biomass*(1.0-static_cast<double>(biomass)/capacity)*factor;
        biomass += std::min(capacity-biomass, sprout+static_cast<int>(std::round(growth)));
        seeds -= sprout;
    }
};
}
