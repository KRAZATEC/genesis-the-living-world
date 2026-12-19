#include "ecology.hpp"
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/godot.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/utility_functions.hpp>
using namespace godot;

namespace {
using namespace genesis;
const char* actions[]={"Explore","Rest","Feed","Hunt","Scavenge","Flee","Pair"};
int checked(const Variant& v,int low,int high) {
    if(v.get_type()!=Variant::INT || int64_t(v)<low || int64_t(v)>high)
        throw std::invalid_argument("integer");
    return int(v);
}
Point point(const Variant& v, float bound) {
    if(v.get_type()!=Variant::VECTOR2) throw std::invalid_argument("point");
    Vector2 p=v;
    if(!(std::abs(p.x)<=bound && std::abs(p.y)<=bound)) throw std::invalid_argument("bounds");
    return {p.x,p.y};
}
Vector2 vec(Point p){return {p.x,p.y};}
class GenesisKernel : public RefCounted {
    GDCLASS(GenesisKernel, RefCounted)
    std::vector<Point> angles;
protected:
    static void _bind_methods(){
        ClassDB::bind_method(D_METHOD("configure","angles"),&GenesisKernel::configure);
        ClassDB::bind_method(D_METHOD("step","state","rows","bodies","stock","habitat","reachable"),&GenesisKernel::step);
        ClassDB::bind_method(D_METHOD("grow","capacity","stock","seeds","sun","rain","temperature","drought"),&GenesisKernel::grow);
    }
public:
    bool configure(const PackedVector2Array& table) {
        if(table.size()!=6485 || !angles.empty())return false;
        for(int i=0;i<6485;++i) {
            auto v=table[i];
            if(!v.is_finite() || std::abs(v.length_squared()-1)>1e-5)return false;
            angles.push_back({v.x,v.y});
        }
        return true;
    }
    Array grow(PackedInt32Array caps,PackedInt32Array stock,PackedInt32Array seeds,int sun,int rain,int temp,bool dry) {
        if(caps.size()!=16384 || stock.size()!=16384 || seeds.size()!=16384) return {};
        int gain=0;
        int* b=stock.ptrw();int* s=seeds.ptrw();
        try {
            for(int i=0;i<16384;++i){
                Cell c{caps[i],b[i],s[i]};
                c.grow(sun,rain,temp,dry);
                gain+=c.biomass-b[i];b[i]=c.biomass;s[i]=c.seeds;
            }
        } catch(const std::exception&){return {};}
        return Array::make(stock,seeds,gain);
    }
    Array step(const Array& state,const Array& rows,const Array& bodies,PackedInt32Array stock,
               const PackedByteArray& habitat,const PackedByteArray& reachable){
        if(state.size()!=7 || rows.size()>1000 || bodies.size()>50000 || stock.size()!=16384 ||
           habitat.size()!=16384 || reachable.size()!=16384) return {};
        try {
            Tick t{};
            if(angles.size()!=6485)return {};
            t.angles=angles;
            t.number=checked(state[0],1,2147483647);t.seed=int64_t(state[1]);
            if(state[1].get_type()!=Variant::INT || t.seed<0) return {};
            t.temperature=checked(state[2],-1000,1000);t.next=checked(state[3],1,50001);
            for(int i=0;i<3;++i)t.room[i]=bool(state[i+4]);
            t.habitat={habitat.ptr(),16384};t.reachable={reachable.ptr(),16384};t.plants={stock.ptrw(),16384};
            for(auto value:t.plants)if(value<0 || value>100000)return {};
            t.live.reserve(rows.size());
            for(int i=0;i<rows.size();++i) {
                Array r=rows[i];
                if(r.size()!=15) return {};
                Animal a{};
                a.id=checked(r[0],1,t.next-1);a.kind=checked(r[1],0,2);
                a.pos=point(r[2],512);a.dir=point(r[3],1.001f);a.travel=point(r[4],1);
                a.energy=checked(r[5],0,100000);a.hp=checked(r[6],1,100);a.age=checked(r[7],0,6000);
                a.cooldown=int64_t(r[8]);a.ready=int64_t(r[9]);a.rng=checked(r[10],1,2147483646);
                a.action=checked(r[11],0,6);a.target=checked(r[12],-50000,50000);a.depth=checked(r[13],0,50000);
                Array g=r[14];if(g.size()!=5)return {};
                for(int j=0;j<5;++j)a.genes[j]=checked(g[j],60,140);
                t.live.push_back(a);
            }
            for(int i=0;i<bodies.size();++i) {
                Array r=bodies[i];if(r.size()!=3)return {};
                t.bodies.push_back({checked(r[0],1,t.next-1),checked(r[1],1,106000),point(r[2],512)});
            }
            t.run([&](int id){
                String key=String("clock-1/")+String::num_int64(t.seed)+"/agent/"+String::num_int64(id);
                return 1+key.sha256_text().left(8).hex_to_int()%2147483646;
            });
            Array updates,remains,events,children;
            for(auto& a:t.live){
                Dictionary scores;
                if(a.sensed)for(int j=0;j<7;++j)scores[actions[j]]=a.scores[j];
                updates.push_back(Array::make(vec(a.pos),vec(a.dir),vec(a.travel),a.energy,a.hp,a.age,a.cooldown,
                    a.ready,a.rng,a.action,a.target,a.cause,scores));
            }
            for(auto& b:t.bodies)remains.push_back(b.stock);
            for(auto& e:t.attacks)events.push_back(Array::make(e[0],e[1]));
            for(auto& e:t.births){
                auto& a=e.child;
                Array genes,before;
                for(int j=0;j<5;++j){genes.push_back(a.genes[j]);before.push_back(e.before[j]);}
                children.push_back(Array::make(e.first,e.second,a.id,a.rng,vec(a.dir),genes,before));
            }
            return Array::make(updates,remains,events,children,stock,t.grazed,t.scavenged,t.candidates,t.peak,t.suppressed);
        } catch(const std::exception&){return {};}
    }
};

void start(ModuleInitializationLevel level) {
    if(level==MODULE_INITIALIZATION_LEVEL_SCENE) GDREGISTER_CLASS(GenesisKernel);
}
void stop(ModuleInitializationLevel){}
}
extern "C" GDExtensionBool GDE_EXPORT genesis_init(GDExtensionInterfaceGetProcAddress api,
        GDExtensionClassLibraryPtr lib,GDExtensionInitialization* init) {
    GDExtensionBinding::InitObject binding(api,lib,init);
    binding.register_initializer(start);
    binding.register_terminator(stop);
    binding.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
    return binding.init();
}
