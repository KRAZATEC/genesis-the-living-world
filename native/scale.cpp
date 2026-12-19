// Synthetic all-sense tick. Exercises the production core without changing world caps.
#include "ecology.hpp"
#include <chrono>
#include <iostream>

int main() {
    using namespace genesis;
    using Clock=std::chrono::steady_clock;
    std::vector<std::uint8_t> land(16384,2), reach(16384,1);
    std::vector<int> stock(16384,10000);
    std::vector<Point> angles(6485,Point{1,0});
    for(int n : {300,1000,2000,10000}) {
        std::vector<Animal> source;
        std::int64_t stream=101;
        for(int i=1;i<=n;++i) {
            Animal a{};
            a.id=i;
            a.kind=i%3;
            a.hp=100;
            a.energy=60000;
            a.genes.fill(100);
            stream=advance(stream);
            a.pos.x=float(stream%51200)*.01f;
            stream=advance(stream);
            a.pos.y=float(stream%51200)*.01f;
            a.dir={1,0};
            a.rng=stream;
            source.push_back(a);
        }
        std::vector<double> samples;
        int peak=0;
        for(int rep=-10;rep<200;++rep) {
            Tick t{};
            t.number=1;
            t.next=n+1;
            t.habitat=land;
            t.reachable=reach;
            auto plants=stock;
            t.plants=plants;
            t.angles=angles;
            t.live=source;
            const auto begin=Clock::now();
            t.run([](int id){return id;});
            const auto elapsed=std::chrono::duration<double,std::micro>(Clock::now()-begin).count();
            if(t.deaths || t.peak>64 || !t.births.empty())return 1;
            peak=max(t.peak,peak);
            if(rep>=0)samples.push_back(elapsed);
        }
        std::sort(samples.begin(),samples.end());
        std::cout<<"CORE_ONLY n "<<n<<" peak "<<peak<<" p50_us "<<samples[100]<<" p95_us "<<samples[190]<<'\n';
    }
}
