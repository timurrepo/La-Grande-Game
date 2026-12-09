#pragma once
#include <vector>
#include <string>
#include <array>
#include <random>
#include <cmath>
#include <algorithm>
namespace rift {
struct V {float x=0,z=0; V operator+(V b)const{return{x+b.x,z+b.z};} V operator-(V b)const{return{x-b.x,z-b.z};} V operator*(float s)const{return{x*s,z*s};}};
inline float len(V v){return std::sqrt(v.x*v.x+v.z*v.z);} inline V unit(V v){float l=len(v);return l>0.0001f?v*(1/l):V{};} inline float dot(V a,V b){return a.x*b.x+a.z*b.z;} inline float dist(V a,V b){return len(a-b);} inline float clamp(float v,float a,float b){return std::max(a,std::min(b,v));}
enum class Mode { Clash, Crystal, Zone, Survival, Payload };
struct Hero {const char* name; const char* role; const char* description; const char* weapon; float hp,speed,damage,range,rate,projectile,spread; int pellets; unsigned color;};
extern const std::array<Hero,10> heroes;
struct Wall {V p; float w,d; int kind;};
struct Map {const char* name; const char* theme; float extent; unsigned ground,accent; std::vector<Wall> walls; std::vector<V> bushes;};
Map makeMap(int index);
struct Fighter {int id=0,team=0,hero=0; V p,aim{0,1},move; float hp=0,maxHp=0,ammo=3,reload=0,cooldown=0,super=0,shield=0,respawn=0,hit=0,ai=0,invuln=0; int crystals=0,kills=0,deaths=0; bool alive=true;};
struct Shot {int id,owner,team; V p,v; float ttl,damage,radius; bool super;};
struct Pickup {int id,kind; V p; float ttl;};
struct Event {enum Kind {Fire,Hit,Elim,Collect,Super,Respawn,Score,End} kind; V p; int actor,other;};
struct Input {V move,aim; bool fire=false,super=false,dash=false;};
struct Game {
 Map map; Mode mode; std::vector<Fighter> fighters; std::vector<Shot> shots; std::vector<Pickup> pickups; std::vector<Event> events; std::mt19937 rng; int score[2]{0,0}; float time=0,remaining=150,zone[2]{0,0},payload=0,spawnTimer=0,hold=0,dashCD=0; int winner=-2,nextID=100,holdTeam=-1; bool ended=false; int difficulty=1,level=1;
 Game(int hero,int mapIndex,Mode mode,unsigned seed=1,int difficulty=1,int level=1);
 void update(float dt,Input input); bool blocked(V p,float r)const; bool lineClear(V a,V b)const; void fire(Fighter& f,V aim,bool super); void damage(Fighter& f,float amount,int owner); void kill(Fighter& f,int owner); V spawn(int team,int slot)const; int nearest(const Fighter& f)const; float rnd(float a,float b); void finish(int w); void moveFighter(Fighter& f,V delta); void collect(Fighter& f,Pickup& p); bool hidden(const Fighter& f)const;
};
}
