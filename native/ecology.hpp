#pragma once
#include "model.hpp"
#include <array>
#include <span>
#include <vector>
#include <unordered_map>

namespace genesis {
using std::min, std::max;
struct Point {
    float x{}, y{};
    Point operator+(Point b) const {return {x+b.x,y+b.y};}
    Point operator-(Point b) const {return {x-b.x,y-b.y};}
    Point operator*(float f) const {return {x*f,y*f};}
    float squared() const {return x*x+y*y;}
    bool zero() const {return std::abs(x)<1e-5f && std::abs(y)<1e-5f;}
    Point unit() const {
        float n=std::sqrt(squared());
        return n==0 ? Point{} : Point{x/n,y/n};
    }
    Point turn(Point unit_angle) const {
        float c=unit_angle.x,s=unit_angle.y;
        return {x*c-y*s,x*s+y*c};
    }
    int cell() const {
        if (!(x>=0 && x<512 && y>=0 && y<512)) return -1;
        return int(y/4)*128+int(x/4);
    }
    int bin() const {return int(y/16)*32+int(x/16);}
};
enum Action {Explore,Rest,Feed,Hunt,Scavenge,Flee,Pair};
struct Animal {
    int id{},kind{},energy{},hp{},age{},target{},action{},depth{};
    std::int64_t cooldown{},ready{},rng{};
    Point pos{},dir{},travel{};
    std::array<int,5> genes{};
    std::array<double,7> scores{};
    bool sensed{};
    int cause{};
    int draw(){rng=advance(rng);return int(rng);}
};
struct Body {int id,stock; Point pos;};
struct Birth {
    int first,second;
    Animal child;
    std::array<int,5> before{};
};
struct Tick {
    std::int64_t number,seed;
    int temperature,next;
    std::array<bool,3> room;
    std::span<const std::uint8_t> habitat,reachable;
    std::span<int> plants;
    std::span<const Point> angles;
    std::vector<Animal> live;
    std::vector<Body> bodies;
    std::vector<Birth> births;
    std::vector<std::array<int,2>> attacks;
    int candidates{},peak{},grazed{},scavenged{},suppressed{},deaths{};
    // Positive bin entries are 1-based animal indices, negative entries are bodies.
    std::array<std::vector<int>,1024> bins;
    std::unordered_map<int,int> index;
    bool fertile(const Animal& a) const {
        return a.age>=150 && number>=a.ready && a.energy>=53000 && a.hp>50;
    }
    void insert(Point p,int id,int slot) {
        if (p.cell()<0 || !index.emplace(id,slot).second) throw std::invalid_argument("record");
        auto& bin=bins[p.bin()];
        if (bin.size()<32) bin.push_back(slot);
    }
    void sense(Animal& a) {
        a.sensed=true;
        int bucket=a.pos.bin(),seen=0,mate=0;
        double radius=min(16.,15.*a.genes[1]*.01),nearest=radius*radius;
        bool seeking=room[a.kind] && fertile(a);
        double mate_d=a.kind?256:100;
        Point avoid{},goal=a.pos;
        a.target=0;
        for (int offset:{0,-1,1,-32,32,-31,31,-33,33}) {
            int key=bucket+offset;
            if(key<0 || key>=1024 || std::abs(key%32-bucket%32)>1) continue;
            for(int slot:bins[key]) {
                Animal* b=slot>0?&live[slot-1]:nullptr;
                if(b==&a) continue;
                if(seen>=64) break;
                ++seen;
                int id=b?b->id:-bodies[-slot-1].id;
                auto p=b?b->pos:bodies[-slot-1].pos;
                auto delta=p-a.pos;
                double d=delta.squared();
                if(b && d<2.25) {
                    float den=float(d+.05);
                    avoid=avoid-Point{delta.x/den,delta.y/den};
                }
                if(seeking && b && b->kind==a.kind && (d<mate_d || (d==mate_d && id<mate)) && fertile(*b)) {
                    mate=id; mate_d=d;
                }
                bool valid=b ? ((a.kind==0 && b->kind==1)||(a.kind==1 && b->kind==0)) : a.kind==2;
                if(valid && (d<nearest || (d==nearest && std::abs(id)<std::abs(a.target)))) {
                    a.target=id;nearest=d;goal=p;
                }
            }
        }
        if(seeking && a.kind && !mate) {
            double closest=4096;
            for(int dz=-4;dz<=4 && seen<64;++dz) {
                int z=bucket/32+dz;
                if(z<0 || z>=32) continue;
                for(int dx=-4;dx<=4 && seen<64;++dx) {
                    int x=bucket%32+dx;
                    if(x<0 || x>=32 || (std::abs(dx)<=1 && std::abs(dz)<=1)) continue;
                    for(int slot:bins[z*32+x]) {
                        if(seen>=64) break;
                        ++seen;
                        if(slot<0) continue;
                        auto& b=live[slot-1];
                        if(b.kind!=a.kind || !fertile(b)) continue;
                        double d=(a.pos-b.pos).squared();
                        if(d<closest || (d==closest && b.id<mate)){mate=b.id;closest=d;}
                    }
                }
            }
        }
        candidates+=seen;
        peak=max(peak,seen);
        double hunger=1.-a.energy*.00001;
        bool food=plants[a.pos.cell()]>600;
        bool hunting=a.kind==1 && a.target && a.energy<=60000;
        a.scores={.19,a.energy>85000 && !seeking?.36:.04,
            food && (a.kind==0 || (a.kind==2 && !a.target && a.energy<69000))?hunger:0.,
            hunting?.48+hunger*.45:0.,a.kind==2 && a.target?.55+hunger*.4:0.,
            a.kind==0 && a.target?std::clamp((1-std::sqrt(nearest)/radius)*a.genes[2]*.015,0.,1.):0.,
            mate && seeking?.87:0.};
        double best=-1;
        int intent=a.action;
        for(int i=0;i<7;++i) {
            double score=a.scores[i]+(i==a.action?.04:0);
            if(score>best){best=score;intent=i;}
        }
        a.action=a.kind==0 && a.target && nearest<49?Flee:intent;
        Point v=a.dir;
        switch(a.action) {
            case Pair: a.target=mate;v=live[index.at(mate)-1].pos-a.pos;break;
            case Flee: v=a.pos-goal;break;
            case Hunt: case Scavenge: v=goal-a.pos;break;
            case Feed: case Rest: a.target=0;v={};break;
            default: a.target=0;if(a.age%16==0) v=v.turn(angles[6283+a.draw()%201]);
        }
        if(!v.zero()) a.dir=(v.unit()+avoid*.18f).unit();
        double pace=a.kind==1?.46:.31;
        if(a.action==Explore) pace*=.65;
        a.travel=v.zero()?Point{}:a.dir*float(pace)*float(a.genes[0])*.01f;
    }
    void claim(Animal& a) {
        if(!a.hp) return;
        if(a.action==Feed) {
            auto& stock=plants[a.pos.cell()];
            int amount=std::clamp(stock-300,0,a.kind==0?350:120);
            stock-=amount;grazed+=amount;a.energy+=int(amount*.8);
        } else if(a.action==Hunt && number>=a.cooldown && a.target>0 && index.contains(a.target)) {
            auto& b=live[index.at(a.target)-1];
            if(b.hp && (b.pos-a.pos).squared()<=4) {
                b.hp=max(0,b.hp-35);a.cooldown=number+6;
                attacks.push_back({a.id,b.id});
                if(!b.hp){int meal=min(b.energy,40000);b.energy-=meal;a.energy+=int(meal*.8);}
            }
        } else if(a.action==Scavenge && a.target<0 && index.contains(a.target)) {
            auto& b=bodies[-index.at(a.target)-1];
            if((b.pos-a.pos).squared()<=4) {
                int meal=min(b.stock,1800);
                b.stock-=meal;scavenged+=meal;a.energy+=int(meal*.8);
                if(!b.stock) index.erase(a.target);
            }
        }
        a.energy=min(a.energy,100000);
    }
    void cost(Animal& a) {
        ++a.age;
        int stress=max(0,std::abs(temperature-(a.genes[4]*3-100))-90);
        int upkeep=4+int(a.genes[3]*.03+a.genes[1]*.015+double(std::sqrt(a.travel.squared()))*26+stress*.075);
        a.energy=max(0,a.energy-upkeep);
        if(!a.hp) a.cause=1;
        else if(a.age>=4200+((a.id*7919LL+seed%1801)%1801)) a.cause=2;
        else if(!a.energy && !(a.hp=max(0,a.hp-2))) a.cause=3;
        if(a.cause){++deaths;index.erase(a.id);}
    }
    template<class Stream> void run(Stream derive) {
        for(int i=0;i<int(live.size());++i) insert(live[i].pos,live[i].id,i+1);
        for(int i=0;i<int(bodies.size());++i) {
            auto& b=bodies[i];
            b.stock-=25;
            if(b.stock>0) insert(b.pos,-b.id,-i-1);
        }
        for(auto& a:live) {
            if(!a.age || number<=3 || (number+a.id)%5==0 || (!a.target && a.action>Feed)) sense(a);
        }
        for(auto& a:live) if(a.travel.squared()!=0) {
            auto p=a.pos+a.travel;
            int cell=p.cell();
            if(cell>=0 && reachable[cell] && habitat[cell]==2) a.pos=p;
            else {a.travel={};a.dir=a.dir.turn(angles[6484]);}
        }
        for(auto& a:live) claim(a);
        for(auto& a:live) cost(a);
        for(auto& a:live) {
            if(!index.contains(a.target)) a.target=0;
            if(a.cause || a.action!=Pair || !room[a.kind] || !fertile(a) || a.target<=0) continue;
            auto& b=live[index.at(a.target)-1];
            if(&a==&b || a.kind!=b.kind || !fertile(b) || (a.pos-b.pos).squared()>5) continue;
            if(live.size()+births.size()-deaths>=1000 || next>50000){++suppressed;continue;}
            Birth event{a.id,b.id,{}};
            auto& c=event.child;
            c.id=next++;c.kind=a.kind;c.depth=max(a.depth,b.depth)+1;c.rng=derive(c.id);
            c.pos=a.pos;c.energy=30000;c.hp=100;
            c.dir=angles[c.draw()%6283];
            for(int i=0;i<5;++i) {
                c.draw();
                int g=c.draw()%2?a.genes[i]:b.genes[i];
                event.before[i]=g;
                if(c.draw()%10==0) g=std::clamp(g+(c.draw()%2?5:-5),60,140);
                c.genes[i]=g;
            }
            births.push_back(event);
            a.energy-=18000;b.energy-=18000;a.ready=b.ready=number+750;
        }
    }
};
}
