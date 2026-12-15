#ifndef RECOVERY_HOST_H
#define RECOVERY_HOST_H
/* Day 53: record, media, and VM block-view services.
 * rh_dispatch_records retains the stage-3 record-only routing boundary;
 * false is internal routing information, never a guest result value. */
#include "block-storage.h"
#include <sys/stat.h>
#include <fcntl.h>
#include <unistd.h>
#include <dirent.h>
#include <errno.h>
#include <stdint.h>
#include <stdbool.h>
#include <stdlib.h>
#include <stdio.h>
#include <string.h>
#if defined(__APPLE__) || defined(__linux__)
#include <sys/random.h>
#endif


typedef struct {
    uint32_t state, failure, stage, view_kind;
    bool owned, source;
    char id[17], source_id[17], name[32];
    uint8_t *original, *edited;
    char partial[64][17];
    size_t partial_count;
} RecoveryHost;
typedef struct {
    uint32_t result, stage;
    bool acquired, published, synced, cleanup, removed, id_removed;
} RecoveryIoResult;
typedef struct { uint32_t kind; char id[17], name[32]; size_t length; uint8_t *payload; } RecoveryRecord;
typedef struct { size_t count; char ids[64][17]; } RecoveryIdList;
typedef struct {
    uint8_t request[128], body[512];
    uint8_t *memory;
    size_t size;
    uint32_t request_address;
    uint32_t operation, address, length, index;
    bool id_out, name_out, body_out;
    uint32_t stage;
} RecoveryCall;

/* Macro substitution is confined to test translation units. */
#ifndef RH_OPENAT
#define RH_OPENAT openat
#define RH_FSTATAT fstatat
#define RH_FSTAT fstat
#define RH_MKDIRAT mkdirat
#define RH_FDOPENDIR fdopendir
#define RH_READDIR readdir
#define RH_CLOSEDIR closedir
#define RH_READ read
#define RH_WRITE write
#define RH_FSYNC fsync
#define RH_CLOSE close
#define RH_LINKAT linkat
#define RH_RENAMEAT renameat
#define RH_UNLINKAT unlinkat
#define RH_MALLOC malloc
#define RH_FREE free
#endif

#ifndef RH_LINK_RAN
#define RH_LINK_RAN() true
#define RH_RENAME_RAN() true
#endif

static inline uint32_t rh_be(const uint8_t *p) { return (uint32_t)p[0]<<24 | (uint32_t)p[1]<<16 | (uint32_t)p[2]<<8 | p[3]; }
static inline void rh_store(uint8_t *p, uint32_t n) { p[0]=(uint8_t)(n>>24);p[1]=(uint8_t)(n>>16);p[2]=(uint8_t)(n>>8);p[3]=(uint8_t)n; }
static inline RecoveryIoResult rh_result(uint32_t result, uint32_t stage) { RecoveryIoResult r={0};r.result=result;r.stage=stage;return r; }
static inline bool rh_zero(const uint8_t *p, size_t n) { for(size_t i=0;i<n;i++) if(p[i]) return false; return true; }
static inline bool rh_alnum(unsigned c) { return (c>='a'&&c<='z')||(c>='A'&&c<='Z')||(c>='0'&&c<='9'); }
static inline bool rh_name(const char *p) {
    size_t i=0; for(;i<32&&p[i];i++) if(!rh_alnum((unsigned char)p[i]) && !(i && (p[i]=='.'||p[i]=='_'||p[i]=='-'))) return false;
    return i>0 && i<32 && rh_zero((const uint8_t*)p+i,32-i);
}
static inline bool rh_id(const char *p) {
    for(size_t i=0;i<16;i++) if(!((p[i]>='0'&&p[i]<='9')||(p[i]>='a'&&p[i]<='f'))) return false;
    return p[16]==0;
}
static inline uint64_t rh_id_value(const char *p) { uint64_t n=0;for(size_t i=0;i<16;i++) n=n*16+(unsigned)(p[i]<='9'?p[i]-'0':p[i]-'a'+10);return n; }
static inline uint32_t rh_crc(const uint8_t *p, size_t n) {
    uint32_t c=0xffffffff;for(size_t i=0;i<n;i++){c^=p[i];for(unsigned j=0;j<8;j++)c=(c>>1)^((c&1)?0xedb88320:0);}return c^0xffffffff;
}
static inline const char *rh_record_name(unsigned k) { static const char *names[]={"", "body.rec","before.rec","after.rec"};return names[k]; }
static inline const char *rh_temp_name(unsigned k) { static const char *names[]={"", ".body.rec.tmp",".before.rec.tmp",".after.rec.tmp"};return names[k]; }
static inline bool rh_dot(const char *s) { return !strcmp(s,".")||!strcmp(s,".."); }
static inline int rh_known(const char *s) { for(unsigned k=1;k<=3;k++) if(!strcmp(s,rh_record_name(k))||!strcmp(s,rh_temp_name(k)))return (int)k; return 0; }
static inline uint32_t rh_type(int parent,const char *name,bool directory) {
    struct stat st;
    if(RH_FSTATAT(parent,name,&st,AT_SYMLINK_NOFOLLOW))return errno==ENOENT?2:7;
    return (directory?S_ISDIR(st.st_mode):S_ISREG(st.st_mode))?0:6;
}
static inline int rh_open(int parent,const char *name,bool directory,uint32_t *result) {
    *result=rh_type(parent,name,directory);if(*result)return -1;
    int fd=RH_OPENAT(parent,name,O_RDONLY|O_NOFOLLOW|(directory?O_DIRECTORY:0));
    if(fd<0){*result=7;return -1;}
    struct stat st;
    if(RH_FSTAT(fd,&st)){*result=7;RH_CLOSE(fd);return -1;}
    if(!(directory?S_ISDIR(st.st_mode):S_ISREG(st.st_mode))){*result=6;RH_CLOSE(fd);return -1;}
    return fd;
}
static inline void rh_close_result(int fd,RecoveryIoResult *r,bool uncertain) {
    if(fd>=0&&RH_CLOSE(fd)&&!r->result){r->result=uncertain?8:7;}
}
static inline int rh_root(uint32_t *result) { return rh_open(AT_FDCWD,".vm-recovery",true,result); }
static inline int rh_id_dir(const char *id,RecoveryIoResult *r) {
    uint32_t n=0;int root=rh_root(&n);if(root<0){r->result=n;return -1;}
    int fd=rh_open(root,id,true,&n);r->result=n;rh_close_result(root,r,false);
    if(r->result&&fd>=0){rh_close_result(fd,r,false);return -1;}return fd;
}
static inline RecoveryIoResult rh_scan_ids(RecoveryIdList *out) {
    RecoveryIdList list={0};uint32_t n=0;int root=rh_root(&n);
    if(root<0){if(n==2){*out=list;return rh_result(0,5);}return rh_result(n,5);}
    RecoveryIoResult r=rh_result(0,5);DIR *d=RH_FDOPENDIR(root);
    if(!d){rh_close_result(root,&r,false);return rh_result(7,5);}
    size_t visited=0;struct dirent *e;
    for(;;){errno=0;e=RH_READDIR(d);if(!e){if(errno)r.result=7;break;}
        if(rh_dot(e->d_name))continue;
        if(++visited>128){r.result=6;break;}
        if(strlen(e->d_name)!=16||!rh_id(e->d_name)){r.result=6;break;}
        n=rh_type(dirfd(d),e->d_name,true);if(n){r.result=n;break;}
        if(list.count==64){r.result=3;break;}
        memcpy(list.ids[list.count++],e->d_name,17);
    }
    if(RH_CLOSEDIR(d)&&!r.result)r.result=7;
    if(!r.result){for(size_t i=0;i<list.count;i++)for(size_t j=i+1;j<list.count;j++)if(strcmp(list.ids[i],list.ids[j])>0){char t[17];memcpy(t,list.ids[i],17);memcpy(list.ids[i],list.ids[j],17);memcpy(list.ids[j],t,17);}*out=list;}
    return r;
}
static inline int rh_random(uint8_t bytes[8]) {
#ifdef RH_RANDOM
    return RH_RANDOM(bytes);
#elif defined(__APPLE__)
    return getentropy(bytes,8);
#elif defined(__linux__)
    return getrandom(bytes,8,0)==8?0:-1;
#else
    (void)bytes;errno=ENOSYS;return -1;
#endif
}
static inline RecoveryIoResult rh_create_id_record(char out_id[17]) {
    RecoveryIdList list={0};RecoveryIoResult r=rh_scan_ids(&list);r.stage=2;
    if(r.result)return r;if(list.count==64)return rh_result(3,2);
    uint32_t n=0;int root=rh_root(&n);
    if(root<0&&n==2){
        if(RH_MKDIRAT(AT_FDCWD,".vm-recovery",0700))return rh_result(7,2);
        root=rh_root(&n);if(root<0)return rh_result(8,10);
        int parent=RH_OPENAT(AT_FDCWD,".",O_RDONLY|O_DIRECTORY|O_NOFOLLOW);
        if(parent<0)r=rh_result(8,10);else{if(RH_FSYNC(parent))r=rh_result(8,10);rh_close_result(parent,&r,true);}
    }
    if(root<0)return rh_result(n,2);
    if(r.result){rh_close_result(root,&r,true);return r;}
    static const char hex[]="0123456789abcdef";
    for(unsigned attempt=0;attempt<32;attempt++){
        uint8_t bytes[8];char id[17]={0};if(rh_random(bytes)){r.result=7;break;}
        for(unsigned i=0;i<8;i++){id[2*i]=hex[bytes[i]>>4];id[2*i+1]=hex[bytes[i]&15];}
        if(RH_MKDIRAT(root,id,0700)){if(errno==EEXIST)continue;r.result=7;break;}
        memcpy(out_id,id,17);r.acquired=true;
        if(RH_FSYNC(root)){r.result=8;r.stage=10;}break;
    }
    if(!r.acquired&&!r.result)r.result=7;
    if(r.acquired&&!r.result)r.stage=10;
    rh_close_result(root,&r,r.acquired);return r;
}
static inline void rh_record_dispose(RecoveryRecord *r) { RH_FREE(r->payload);memset(r,0,sizeof(*r)); }
static inline RecoveryIoResult rh_read_record(const char id[17],uint32_t kind,RecoveryRecord *out) {
    RecoveryIoResult r=rh_result(0,5);
    if(kind<1||kind>3||!rh_id(id))return rh_result(5,5);
    int dir=rh_id_dir(id,&r);if(dir<0)return r;
    uint32_t n=0;int fd=rh_open(dir,rh_record_name(kind),false,&n);r.result=n;
    uint8_t *bytes=NULL;struct stat st;size_t length=0;
    if(fd>=0){
        if(RH_FSTAT(fd,&st))r.result=7;
        else if(st.st_size<64||st.st_size>(kind==1?576:8256))r.result=5;
        else{length=(size_t)st.st_size;bytes=RH_MALLOC(length);if(!bytes)r.result=7;
            else if(RH_READ(fd,bytes,length)!=(ssize_t)length)r.result=7;}
    }
    /* Missing/invalid is a normal META status only if required closes succeed. */
    uint32_t classification=r.result;
    if(classification==2||classification==5)r.result=0;
    rh_close_result(fd,&r,false);rh_close_result(dir,&r,false);
    if(!r.result)r.result=classification;
    RecoveryRecord record={0};
    if(!r.result){
        uint64_t value=rh_id_value(id);bool valid=!memcmp(bytes,"HVMREC01",8)&&bytes[8]==kind&&rh_zero(bytes+9,3)&&rh_zero(bytes+60,4);
        for(unsigned i=0;i<8;i++)if(bytes[12+i]!=(uint8_t)(value>>(56-i*8)))valid=false;
        size_t payload=rh_be(bytes+20),namelen=bytes[24];
        valid=valid&&payload==length-64&&(kind==1?payload<=512:payload==8192)&&namelen>0&&namelen<=31;
        if(valid){memcpy(record.name,bytes+25,namelen);valid=rh_name(record.name)&&strlen(record.name)==namelen&&rh_zero(bytes+25+namelen,31-namelen);}
        uint32_t crc=rh_be(bytes+56);memset(bytes+56,0,4);valid=valid&&rh_crc(bytes,length)==crc;
        if(!valid)r.result=5;
        else{memmove(bytes,bytes+64,payload);record.payload=bytes;record.length=payload;record.kind=kind;memcpy(record.id,id,17);*out=record;bytes=NULL;}
    }
    RH_FREE(bytes);return r;
}
/* C5: only documented macOS native errors prove no link was created.
 * Linux remains conservative until its API/host verification is complete. */
static inline bool rh_link_unchanged(int error) {
#ifdef __APPLE__
    return error==EEXIST||error==EACCES||error==EROFS||error==EXDEV||error==ENOENT;
#else
    (void)error;return false;
#endif
}
static inline RecoveryIoResult rh_publish_record(const char id[17],uint32_t kind,const char name[32],const uint8_t *payload,size_t length) {
    uint32_t stage=kind==1?3:kind==2?4:7;RecoveryIoResult r=rh_result(0,stage);
    if(kind<1||kind>3||!rh_id(id)||!rh_name(name)||
       (kind==1?length>512:length!=8192))return rh_result(5,stage);
    int dir=rh_id_dir(id,&r);if(dir<0)return r;
    uint32_t n=rh_type(dir,rh_record_name(kind),false);
    if(n!=2){r.result=n?n:4;rh_close_result(dir,&r,false);return r;}
    n=rh_type(dir,rh_temp_name(kind),false);
    if(n!=2){r.result=n?n:4;rh_close_result(dir,&r,false);return r;}
    uint8_t *bytes=RH_MALLOC(64+length);int fd=-1;
    if(!bytes)r.result=7;
    else{
        memset(bytes,0,64);memcpy(bytes,"HVMREC01",8);bytes[8]=(uint8_t)kind;uint64_t value=rh_id_value(id);
        for(unsigned i=0;i<8;i++)bytes[12+i]=(uint8_t)(value>>(56-i*8));
        rh_store(bytes+20,(uint32_t)length);bytes[24]=(uint8_t)strlen(name);memcpy(bytes+25,name,strlen(name));memcpy(bytes+64,payload,length);rh_store(bytes+56,rh_crc(bytes,64+length));
        fd=RH_OPENAT(dir,rh_temp_name(kind),O_WRONLY|O_CREAT|O_EXCL|O_NOFOLLOW,0600);
        if(fd<0)r.result=errno==EEXIST?4:7;
        else if(RH_WRITE(fd,bytes,64+length)!=(ssize_t)(64+length)||RH_FSYNC(fd))r.result=7;
    }
    rh_close_result(fd,&r,false);RH_FREE(bytes);
    if(!r.result){
        /* Only pre-call fault injection can prove no publication happened.
           Unclassified native errors are conservatively uncertain. */
        if(RH_LINKAT(dir,rh_temp_name(kind),dir,rh_record_name(kind),0))r.result=!RH_LINK_RAN()||rh_link_unchanged(errno)?7:8;
        else{r.published=true;if(RH_FSYNC(dir)){r.result=8;r.stage=10;}else{r.synced=true;if(RH_UNLINKAT(dir,rh_temp_name(kind),0))r.cleanup=true;}}
    }
    if(r.published&&!r.result)r.stage=10;
    rh_close_result(dir,&r,r.published);return r;
}
static inline RecoveryIoResult rh_read_disk(uint8_t out[8192],bool allow_missing,bool *missing) {
    uint32_t n=0;int fd=rh_open(AT_FDCWD,"disk.img",false,&n);RecoveryIoResult r=rh_result(n,5);
    if(fd<0){if(n==2&&allow_missing){*missing=true;r.result=0;}return r;}
    uint8_t *bytes=RH_MALLOC(8192);struct stat st;
    if(!bytes)r.result=7;
    else if(RH_FSTAT(fd,&st))r.result=7;
    else if(st.st_size!=8192)r.result=5;
    else if(RH_READ(fd,bytes,8192)!=8192)r.result=7;
    uint32_t classification=r.result;
    if(classification==5)r.result=0;
    rh_close_result(fd,&r,false);
    if(!r.result)r.result=classification;
    if(!r.result){memcpy(out,bytes,8192);*missing=false;}RH_FREE(bytes);return r;
}
static inline bool rh_rename_unchanged(int error) {
#ifdef __APPLE__
    return error==EACCES||error==EROFS||error==EXDEV||error==ENOENT;
#else
    (void)error;return false;
#endif
}
static inline void rh_disk_temp(char out[30],const char id[17]) {
    snprintf(out,30,".vm-disk-%s.tmp",id);
}
static inline RecoveryIoResult rh_replace_disk(const char id[17],const uint8_t image[8192]) {
    if(!rh_id(id))return rh_result(5,8);
    char temp[30];rh_disk_temp(temp,id);
    RecoveryIoResult r=rh_result(0,8);int parent=RH_OPENAT(AT_FDCWD,".",O_RDONLY|O_DIRECTORY|O_NOFOLLOW);
    if(parent<0)return rh_result(7,8);
    uint32_t target=rh_type(parent,"disk.img",false);
    if(target!=0&&target!=2){r.result=target;rh_close_result(parent,&r,false);return r;}
    /* Only this invocation may clean up a file it created exclusively. */
    int fd=RH_OPENAT(parent,temp,O_RDWR|O_CREAT|O_EXCL|O_NOFOLLOW,0600);
    bool created=fd>=0;uint8_t check[8192];
    if(fd<0)r.result=7;
    else if(RH_WRITE(fd,image,8192)!=8192||RH_FSYNC(fd))r.result=7;
    rh_close_result(fd,&r,false);
    if(!r.result){
        uint32_t n=0;fd=rh_open(parent,temp,false,&n);r.result=n;
        if(fd>=0){struct stat st;
            if(RH_FSTAT(fd,&st)||st.st_size!=8192||RH_READ(fd,check,8192)!=8192)r.result=7;
        }
        rh_close_result(fd,&r,false);if(!r.result&&memcmp(check,image,8192))r.result=7;
    }
    if(!r.result){target=rh_type(parent,"disk.img",false);
        if(target!=0&&target!=2)r.result=target;}
    bool attempted=false;
    if(!r.result){attempted=true;r.stage=9;if(RH_RENAMEAT(parent,temp,parent,"disk.img"))r.result=!RH_RENAME_RAN()||rh_rename_unchanged(errno)?7:8;
        else if(RH_FSYNC(parent)){r.result=8;r.stage=10;}
        else{r.stage=9;bool missing=false;RecoveryIoResult check_result=rh_read_disk(check,false,&missing);if(check_result.result||memcmp(check,image,8192))r.result=8;}}
    if(r.result&&r.result!=8&&created){
        if(RH_UNLINKAT(parent,temp,0))r.cleanup=true;
        if(RH_FSYNC(parent))r.cleanup=true;
    }
    rh_close_result(parent,&r,attempted);return r;
}
static inline void rh_release_media(RecoveryHost *h) { RH_FREE(h->original);RH_FREE(h->edited);h->original=h->edited=NULL; }
static inline void recovery_host_init(RecoveryHost *h) { memset(h,0,sizeof(*h)); }
static inline void recovery_host_dispose(RecoveryHost *h) { rh_release_media(h);memset(h,0,sizeof(*h)); }
static inline bool recovery_host_child_blocked(const RecoveryHost *h) { return h->owned||h->source||h->view_kind||h->original||h->edited; }
static inline RecoveryIoResult rh_check_known(int dir) {
    RecoveryIoResult r=rh_result(0,11);int copy=RH_OPENAT(dir,".",O_RDONLY|O_DIRECTORY|O_NOFOLLOW);
    if(copy<0)return rh_result(7,11);
    DIR *d=RH_FDOPENDIR(copy);if(!d){rh_close_result(copy,&r,false);return rh_result(7,11);}
    size_t count=0;
    for(;;){errno=0;struct dirent *e=RH_READDIR(d);if(!e){if(errno)r.result=7;break;}
        if(rh_dot(e->d_name))continue;
        if(++count>6||!rh_known(e->d_name)){r.result=6;break;}
        r.result=rh_type(dir,e->d_name,false);if(r.result)break;
    }
    if(RH_CLOSEDIR(d)&&!r.result)r.result=7;return r;
}
static inline RecoveryIoResult rh_delete_known(const char id[17]) {
    RecoveryIoResult r=rh_result(0,11);int dir=rh_id_dir(id,&r);if(dir<0)return r;
    r=rh_check_known(dir);
    char temp[30];rh_disk_temp(temp,id);
    uint32_t raw=2;
    if(!r.result){raw=rh_type(AT_FDCWD,temp,false);if(raw!=0&&raw!=2)r.result=raw;}
    for(unsigned k=1;k<=3&&!r.result;k++)for(unsigned t=0;t<2&&!r.result;t++){
        const char *name=t?rh_temp_name(k):rh_record_name(k);uint32_t n=rh_type(dir,name,false);
        if(n==2)continue;
        if(n){r.result=n;break;}
        if(RH_UNLINKAT(dir,name,0)){r.result=7;break;}r.removed=true;
    }
    rh_close_result(dir,&r,false);
    /* Sync even on a retry with no raw name: an earlier unlink may have
       succeeded while its directory sync failed. Keep the ID until confirmed. */
    if(!r.result){
        int parent=RH_OPENAT(AT_FDCWD,".",O_RDONLY|O_DIRECTORY|O_NOFOLLOW);
        if(parent<0)r.result=7;
        else{
            if(raw==0){if(RH_UNLINKAT(parent,temp,0))r.result=7;else r.removed=true;}
            if(!r.result&&RH_FSYNC(parent))r.result=7;
            rh_close_result(parent,&r,false);
        }
    }
    if(!r.result){uint32_t n=0;int root=rh_root(&n);r.result=n;
        if(root>=0){if(RH_UNLINKAT(root,id,AT_REMOVEDIR))r.result=7;
            else{r.id_removed=true;r.stage=10;if(RH_FSYNC(root))r.result=8;}
            rh_close_result(root,&r,r.id_removed);}}
    return r;
}
static inline bool rh_partial(const RecoveryHost *h,const char *id) { for(size_t i=0;i<h->partial_count;i++)if(!strcmp(h->partial[i],id))return true;return false; }
static inline void rh_partial_remove(RecoveryHost *h,const char *id) {
    for(size_t i=0;i<h->partial_count;i++)if(!strcmp(h->partial[i],id)){memmove(h->partial+i,h->partial+i+1,(h->partial_count-i-1)*17);h->partial_count--;break;}
}
static inline void rh_clear_view(RecoveryHost *h) {
    rh_release_media(h);h->owned=h->source=false;h->view_kind=0;memset(h->id,0,17);memset(h->source_id,0,17);memset(h->name,0,32);h->state=0;
}
static inline uint32_t rh_create_id(RecoveryHost *h,RecoveryCall *c) {
    RecoveryIdList list={0};RecoveryIoResult r=rh_scan_ids(&list);c->stage=2;if(r.result)return r.result;
    for(size_t i=h->partial_count;i>0;i--){bool exists=false;for(size_t j=0;j<list.count;j++)if(!strcmp(h->partial[i-1],list.ids[j]))exists=true;if(!exists)rh_partial_remove(h,h->partial[i-1]);}
    r=rh_create_id_record(h->id);c->stage=r.stage;
    if(r.acquired){h->owned=true;c->id_out=true;memcpy(c->request+16,h->id,17);if(h->state==0)h->state=1;}
    return r.result;
}
static inline uint32_t rh_put_body(RecoveryHost *h,RecoveryCall *c) {
    c->stage=5;RecoveryIoResult check=rh_result(0,5);
    int dir=rh_id_dir(h->id,&check);if(dir<0)return check.result;
    for(unsigned i=0;i<2&&!check.result;i++){
        uint32_t found=rh_type(dir,i?rh_temp_name(1):rh_record_name(1),false);
        if(found!=2)check.result=found?found:4;
    }
    rh_close_result(dir,&check,false);if(check.result)return check.result;
    RecoveryIoResult r=rh_publish_record(h->id,1,(char*)c->request+33,c->body,c->length);c->stage=r.stage;return r.result;
}
static inline uint32_t rh_metadata(RecoveryHost *h,RecoveryCall *c,const char *id) {
    RecoveryIoResult r=rh_result(0,5);int dir=rh_id_dir(id,&r);if(dir<0)return r.result;
    r=rh_check_known(dir);rh_close_result(dir,&r,false);if(r.result)return r.result;
    uint32_t state=0,aux=rh_partial(h,id)?1:0;char name[32]={0};
    for(unsigned k=1;k<=3;k++){
        RecoveryRecord record={0};r=rh_read_record(id,k,&record);uint32_t status=0;
        if(r.result==0){status=1;if(!name[0])memcpy(name,record.name,32);else if(strcmp(name,record.name))aux|=4;}
        else if(r.result==5)status=2;
        else if(r.result!=2){rh_record_dispose(&record);return r.result;}
        rh_record_dispose(&record);
        r=rh_result(0,5);dir=rh_id_dir(id,&r);if(dir<0)return r.result;
        uint32_t temp=rh_type(dir,rh_temp_name(k),false);rh_close_result(dir,&r,false);
        if(r.result)return r.result;if(temp!=0&&temp!=2)return temp;
        if(temp==0){aux|=2;if(!status)status=3;}state|=status<<(2*(k-1));
    }
    char raw_name[30];rh_disk_temp(raw_name,id);
    uint32_t raw=rh_type(AT_FDCWD,raw_name,false);
    if(raw==0)aux|=2;else if(raw!=2)return raw;
    memcpy(c->request+33,name,32);c->name_out=true;rh_store(c->request+100,state);rh_store(c->request+104,aux);return 0;
}
static inline uint32_t rh_meta(RecoveryHost *h,RecoveryCall *c) { c->stage=5;return rh_metadata(h,c,(char*)c->request+16); }
static inline uint32_t rh_get_body(RecoveryHost *h,RecoveryCall *c) {
    (void)h;RecoveryRecord record={0};RecoveryIoResult r=rh_read_record((char*)c->request+16,1,&record);c->stage=5;
    if(!r.result&&record.length>c->length){r.result=1;c->stage=1;}
    if(!r.result){memcpy(c->body,record.payload,record.length);memcpy(c->request+33,record.name,32);rh_store(c->request+96,(uint32_t)record.length);c->name_out=c->body_out=true;}
    rh_record_dispose(&record);return r.result;
}
static inline uint32_t rh_list_next(RecoveryHost *h,RecoveryCall *c) {
    RecoveryIdList list={0};RecoveryIoResult r=rh_scan_ids(&list);c->stage=5;if(r.result)return r.result;
    rh_store(c->request+96,(uint32_t)list.count);rh_store(c->request+108,c->index>=list.count?(uint32_t)list.count:c->index+1);
    if(c->index>=list.count)return 2;
    uint32_t result=rh_metadata(h,c,list.ids[c->index]);
    if(!result){memcpy(c->request+16,list.ids[c->index],17);c->id_out=true;}return result;
}
static inline uint32_t rh_begin_save(RecoveryHost *h,RecoveryCall *c) {
    RecoveryRecord record={0};RecoveryIoResult r=rh_read_record(h->id,1,&record);c->stage=5;if(r.result)return r.result;
    uint8_t *original=RH_MALLOC(8192),*edited=RH_MALLOC(8192);bool missing=false;c->stage=4;
    if(!original||!edited)r=rh_result(7,4);
    else{r=rh_read_disk(original,false,&missing);r.stage=4;
        if(!r.result)r=rh_publish_record(h->id,2,record.name,original,8192);}
    if(!r.result){memcpy(edited,original,8192);h->original=original;h->edited=edited;memcpy(h->name,record.name,32);h->state=2;h->view_kind=1;original=edited=NULL;}
    c->stage=r.stage;RH_FREE(original);RH_FREE(edited);rh_record_dispose(&record);return r.result;
}
static inline uint32_t rh_commit(RecoveryHost *h,RecoveryCall *c,const uint8_t *image) {
    c->stage=8;uint32_t target=rh_type(AT_FDCWD,"disk.img",false);
    if(target!=0&&target!=2)return target;
    RecoveryIoResult r=rh_publish_record(h->id,3,h->name,image,8192);c->stage=r.stage;
    bool published=r.published;
    if(!r.result){RecoveryRecord after={0};r=rh_read_record(h->id,3,&after);c->stage=7;
        if(!r.result&&memcmp(after.payload,image,8192))r.result=5;rh_record_dispose(&after);}
    if(!r.result){r=rh_replace_disk(h->id,image);c->stage=r.stage;}
    if(published&&(r.result==5||r.result==6)&&h->state!=6)h->state=5;
    if(!r.result)rh_clear_view(h);return r.result;
}
static inline uint32_t rh_commit_save(RecoveryHost *h,RecoveryCall *c) { return rh_commit(h,c,h->edited); }
static inline uint32_t rh_open_before(RecoveryHost *h,RecoveryCall *c) {
    RecoveryRecord record={0};RecoveryIoResult r=rh_read_record((char*)c->request+16,2,&record);c->stage=5;
    if(!r.result){h->original=record.payload;record.payload=NULL;memcpy(h->source_id,c->request+16,17);memcpy(h->name,record.name,32);h->source=true;h->view_kind=2;h->state=3;}
    rh_record_dispose(&record);return r.result;
}
static inline uint32_t rh_begin_restore(RecoveryHost *h,RecoveryCall *c) {
    uint8_t *current=RH_MALLOC(8192);c->stage=4;if(!current)return 7;
    bool missing=false;RecoveryIoResult r=rh_read_disk(current,true,&missing);r.stage=4;
    if(!r.result&&!missing)r=rh_publish_record(h->id,2,h->name,current,8192);
    if(!r.result)h->state=4;c->stage=r.stage;RH_FREE(current);return r.result;
}
static inline uint32_t rh_commit_restore(RecoveryHost *h,RecoveryCall *c) { return rh_commit(h,c,h->original); }
static inline uint32_t rh_inspect(RecoveryHost *h,RecoveryCall *c) {
    c->stage=5;uint32_t result=rh_metadata(h,c,(char*)c->request+16);if(result)return result;
    RecoveryRecord records[2]={{0},{0}};bool valid[2]={false,false};
    for(unsigned i=0;i<2;i++){RecoveryIoResult r=rh_read_record((char*)c->request+16,i+2,&records[i]);
        if(!r.result)valid[i]=true;else if(r.result!=2&&r.result!=5){result=r.result;break;}}
    if(!result&&!valid[0]&&!valid[1])result=5;
    if(!result){uint8_t image[8192];bool missing=false;RecoveryIoResult r=rh_read_disk(image,false,&missing);uint32_t match=3;
        if(r.result==2)match=4;else if(r.result==5)match=5;else if(r.result)result=r.result;
        else{bool a=valid[0]&&!memcmp(image,records[0].payload,8192),b=valid[1]&&!memcmp(image,records[1].payload,8192);match=a?(b?2:0):(b?1:3);}
        if(!result)rh_store(c->request+104,match);}
    rh_record_dispose(&records[0]);rh_record_dispose(&records[1]);return result;
}
static inline uint32_t rh_delete_check(RecoveryHost *h,RecoveryCall *c) {
    c->stage=11;uint32_t result=rh_metadata(h,c,(char*)c->request+16);
    rh_store(c->request+104,0);return result;
}
static inline uint32_t rh_delete(RecoveryHost *h,RecoveryCall *c) {
    const char *id=(char*)c->request+16;RecoveryIoResult r=rh_delete_known(id);c->stage=r.stage;
    if(r.result&&(r.removed||r.id_removed)){if(!rh_partial(h,id)&&h->partial_count<64)memcpy(h->partial[h->partial_count++],id,17);rh_store(c->request+104,1);}
    else if(!r.result)rh_partial_remove(h,id);return r.result;
}
static inline uint32_t rh_release(RecoveryHost *h,RecoveryCall *c) { (void)c;rh_clear_view(h);return 0; }
static inline uint32_t rh_detail(RecoveryHost *h,RecoveryCall *c) { rh_store(c->request+104,h->state);return 0; }
static inline void rh_failure(RecoveryHost *h,uint32_t result,uint32_t stage) {
    h->failure=result;h->stage=stage;
    if(result==8)h->state=6;
    else if(result==7&&h->state!=6&&recovery_host_child_blocked(h))h->state=5;
}

/* Selected-view failures retain copies/ownership for DETAIL and RELEASE.
 * Return values stay at the old block ABI (0/1); DETAIL classifies the cause. */
static inline uint32_t rh_block_failure(RecoveryHost *h, uint32_t result,
                                        uint32_t stage) {
    h->failure = result;
    h->stage = stage;
    if (h->state != 6) h->state = 5;
    return 1;
}
static inline uint32_t recovery_host_read_block(RecoveryHost *h, uint8_t *memory,
                                                size_t size, uint32_t address,
                                                uint32_t block) {
    if (h->state == 0) return read_block(memory, size, address, block);
    if (!block_range(size, address, block)) return rh_block_failure(h, 1, 5);
    const uint8_t *view = h->state == 2 ? h->edited :
                          (h->state == 3 || h->state == 4) ? h->original : NULL;
    if (!view) return rh_block_failure(h, 4, 5);
    memcpy(memory + address, view + block * BLOCK_BYTES, BLOCK_BYTES);
    return 0;
}
static inline uint32_t recovery_host_write_block(RecoveryHost *h,
                                                 const uint8_t *memory,
                                                 size_t size, uint32_t address,
                                                 uint32_t block) {
    if (h->state == 0) return write_block(memory, size, address, block);
    if (!block_range(size, address, block)) return rh_block_failure(h, 1, 6);
    if (h->state != 2 || !h->edited) return rh_block_failure(h, 4, 6);
    memcpy(h->edited + block * BLOCK_BYTES, memory + address, BLOCK_BYTES);
    return 0;
}

/* Pure ABI preparation covers all 15 management operations. */
static inline bool rh_prepare_call(RecoveryCall *c, uint8_t *memory, size_t size,
                                    uint32_t operation, uint32_t request_address) {
    memset(c,0,sizeof(*c));c->stage=1;
    if(request_address>size||128>size-request_address)return false;
    c->memory=memory;c->size=size;c->operation=operation;c->request_address=request_address;
    memcpy(c->request,memory+request_address,128);
    bool valid=operation>=1&&operation<=15&&rh_be(c->request)==1;
    bool allowed[96]={0};for(unsigned i=0;i<4;i++)allowed[i]=true;
    bool uses_id=operation!=1&&operation!=5&&operation!=8&&operation!=15;
    if(uses_id){for(unsigned i=16;i<33;i++)allowed[i]=true;valid=valid&&rh_id((char*)c->request+16);}
    if(operation==2){for(unsigned i=33;i<65;i++)allowed[i]=true;valid=valid&&rh_name((char*)c->request+33);}
    if(operation==2||operation==4){
        for(unsigned i=8;i<16;i++)allowed[i]=true;
        c->address=rh_be(c->request+8);c->length=rh_be(c->request+12);
        valid=valid&&c->length<=512&&c->address<=size&&c->length<=size-c->address;
        if(valid&&c->length&&(size_t)c->address<(size_t)request_address+128&&
           (size_t)request_address<(size_t)c->address+c->length)valid=false;
    }
    if(operation==5){for(unsigned i=68;i<72;i++)allowed[i]=true;c->index=rh_be(c->request+68);valid=valid&&c->index<=64;}
    for(unsigned i=0;i<96;i++)if(!allowed[i]&&c->request[i])valid=false;
    if(!valid)return false;
    memset(c->request+96,0,32);
    if(operation==2&&c->length)memcpy(c->body,memory+c->address,c->length);
    return true;
}
static inline uint32_t rh_state_result(const RecoveryHost *h,const RecoveryCall *c) {
    static const unsigned permitted[16]={0,9,2,127,127,127,2,4,127,1,8,16,127,127,1,127};
    uint32_t op=c->operation;
    if(op<1||op>15||h->state>6||!(permitted[op]&(1u<<h->state)))return 4;
    if(op==1&&h->owned)return 4;
    if((op==2||op==6||op==7||op==10||op==11)&&
       (!h->owned||strcmp(h->id,(char*)c->request+16)))return 4;
    if((op==13||op==14)&&((h->owned&&!strcmp(h->id,(char*)c->request+16))||
       (h->source&&!strcmp(h->source_id,(char*)c->request+16))))return 4;
    return 0;
}
static inline void rh_finish_call(RecoveryHost *h,RecoveryCall *c,uint32_t result) {
    uint32_t op=c->operation;
    bool reference=op==3||op==4||op==5||op==8||op==12||op==13||op==15;
    if(result&&!(op==5&&result==2))rh_failure(h,result,c->stage);
    else if(!result&&!reference){h->failure=0;h->stage=0;}
    if(op==12||op==13)c->name_out=false;
    if(result){
        c->name_out=c->body_out=false;if(op!=1)c->id_out=false;
        if(!(op==5&&result==2))memset(c->request+96,0,16);
        if(op==14&&(result==7||result==8)&&rh_partial(h,(char*)c->request+16))rh_store(c->request+104,1);
    }
    rh_store(c->request+112,h->failure);rh_store(c->request+116,h->stage);
    memcpy(c->memory+c->request_address+96,c->request+96,32);
    if(c->id_out)memcpy(c->memory+c->request_address+16,c->request+16,17);
    if(c->name_out)memcpy(c->memory+c->request_address+33,c->request+33,32);
    if(c->body_out&&rh_be(c->request+96))memcpy(c->memory+c->address,c->body,rh_be(c->request+96));
}
/* Record-only test boundary: false never becomes a guest result value. */
static inline bool rh_dispatch_records(RecoveryHost *h,uint8_t *memory,size_t size,
                                       uint32_t operation,uint32_t address,uint32_t *result) {
    if(operation>=1&&operation<=15&&operation!=1&&operation!=2&&operation!=3&&
       operation!=4&&operation!=5&&operation!=8&&operation!=15)return false;
    RecoveryCall c;
    if(!rh_prepare_call(&c,memory,size,operation,address)){
        rh_failure(h,1,1);*result=1;return true;
    }
    *result=rh_state_result(h,&c);
    if(!*result)switch(operation){
        case 1:*result=rh_create_id(h,&c);break;
        case 2:*result=rh_put_body(h,&c);break;
        case 3:*result=rh_meta(h,&c);break;
        case 4:*result=rh_get_body(h,&c);break;
        case 5:*result=rh_list_next(h,&c);break;
        case 8:*result=rh_release(h,&c);break;
        case 15:*result=rh_detail(h,&c);break;
    }
    rh_finish_call(h,&c,*result);return true;
}
/* Complete host management entry; VM register handling stays in vm.c. */
static inline uint32_t recovery_host_dispatch(RecoveryHost *h,uint8_t *memory,size_t size,
                                               uint32_t operation,uint32_t address) {
    RecoveryCall c;
    if(!rh_prepare_call(&c,memory,size,operation,address)){rh_failure(h,1,1);return 1;}
    uint32_t result=rh_state_result(h,&c);
    if(!result){
        typedef uint32_t (*Handler)(RecoveryHost*,RecoveryCall*);
        static const Handler handlers[16]={NULL,rh_create_id,rh_put_body,rh_meta,rh_get_body,
            rh_list_next,rh_begin_save,rh_commit_save,rh_release,rh_open_before,
            rh_begin_restore,rh_commit_restore,rh_inspect,rh_delete_check,rh_delete,rh_detail};
        result=handlers[operation](h,&c);
    }
    rh_finish_call(h,&c,result);return result;
}
#endif
