#include "ecology.hpp"
#include <iostream>

using namespace genesis;

int main() {
    std::vector<std::uint8_t> land(16384,2), reach(16384,1);
    std::vector<int> plants(16384,1000);
    std::vector<Point> angles(6485,Point{1,0});
    for (int count : {2,300,1000}) {
        for (bool retired : {false,true}) {
            Tick tick{};
            tick.number=6;
            tick.next=count+1;
            tick.room[0]=true;
            tick.habitat=land;
            tick.reachable=reach;
            tick.plants=plants;
            tick.angles=angles;
            for(int id=1;id<=count;++id) {
                Animal a{};
                a.id=id;
                a.age=retired && id==1 ? 6000 : 200;
                a.hp=100;
                a.energy=60000;
                a.rng=id;
                a.genes.fill(100);
                a.pos=id<=2 ? Point{1,1} : Point{100,100};
                if(id<=2) {a.action=Pair;a.target=3-id;}
                else a.ready=100;
                tick.live.push_back(a);
            }
            tick.run([](int id){return id;});
            if(tick.peak>64 || tick.deaths!=int(retired) ||
               tick.births.size()!=size_t(!retired && count<1000) ||
               (retired && (tick.live[0].cause!=2 || tick.live[1].target))) return 1;
            std::cout<<count<<" animals, retired "<<retired<<", peak "<<tick.peak<<'\n';
        }
    }
    return 0;
}
