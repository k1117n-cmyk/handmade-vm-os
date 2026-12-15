/* Test-only I/O substitutions. The product header has no runtime fault settings. */
#ifndef RECOVERY_RECORD_FAULTS_H
#define RECOVERY_RECORD_FAULTS_H
#include <sys/stat.h>
#include <fcntl.h>
#include <unistd.h>
#include <dirent.h>
#include <errno.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <stdbool.h>
#include <assert.h>
#include <stdio.h>
#if defined(__APPLE__) || defined(__linux__)
#include <sys/random.h>
#endif
static uint32_t rt_operation;
static unsigned rt_io,rt_random_calls,rt_allocations,rt_fds,rt_opens,rt_closes,rt_hits;
static bool rt_fired,rt_link_ran,rt_rename_ran;
static bool rt_second_fired;
static unsigned rt_second_hits;
static bool rt_live[4096];
static const char *rt_function,*rt_mode;
static unsigned rt_at,rt_match_op;
static inline void rt_init(void) {
    rt_function=getenv("RH_FAULT_FN");if(!rt_function)rt_function="none";
    rt_mode=getenv("RH_FAULT_MODE");if(!rt_mode)rt_mode="pre";
    const char *p=getenv("RH_FAULT_AT");rt_at=p?(unsigned)strtoul(p,NULL,10):1;
    p=getenv("RH_FAULT_OP");rt_match_op=p?(unsigned)strtoul(p,NULL,10):0;
}
static inline bool rt_hit(const char *name) {
    rt_io++;
    if(rt_fired||strcmp(rt_function,name)||(rt_match_op&&rt_match_op!=rt_operation)){
        const char *fn=getenv("RH_SECOND_FN"),*op=getenv("RH_SECOND_OP"),*at=getenv("RH_SECOND_AT");
        if(rt_second_fired||!fn||strcmp(fn,name)||(op&&(uint32_t)strtoul(op,NULL,10)!=rt_operation))return false;
        if(++rt_second_hits!=(at?(unsigned)strtoul(at,NULL,10):1))return false;
        rt_second_fired=true;errno=EIO;return true;
    }
    if(++rt_hits!=rt_at)return false;
    rt_fired=true;errno=EIO;return true;
}
static inline void rt_opened(int fd) {
    assert(fd>=0&&fd<4096&&!rt_live[fd]);rt_live[fd]=true;rt_fds++;rt_opens++;
}
static inline void rt_closed(int fd) {
    assert(fd>=0&&fd<4096&&rt_live[fd]);rt_live[fd]=false;rt_fds--;rt_closes++;
}
static inline int rt_openat(int dir,const char *name,int flags,...) {
    if(rt_hit("openat"))return -1;
    int fd=(flags&O_CREAT)?openat(dir,name,flags,0600):openat(dir,name,flags);
    if(fd>=0)rt_opened(fd);return fd;
}
static inline int rt_fstatat(int dir,const char *name,struct stat *s,int flags) {
    if(rt_hit("fstatat")){
        if(!strcmp(rt_mode,"unsupported")){int r=fstatat(dir,name,s,flags);
            if(!r)s->st_mode=(s->st_mode&0777)|S_IFLNK;return r;}
        return -1;
    }
    return fstatat(dir,name,s,flags);
}
static inline int rt_fstat(int fd,struct stat *s) {return rt_hit("fstat")?-1:fstat(fd,s);}
static inline int rt_mkdirat(int dir,const char *name,mode_t mode) {return rt_hit("mkdirat")?-1:mkdirat(dir,name,mode);}
static inline DIR *rt_fdopendir(int fd) {return rt_hit("fdopendir")?NULL:fdopendir(fd);}
static inline struct dirent *rt_readdir(DIR *d) {return rt_hit("readdir")?NULL:readdir(d);}
static inline int rt_closedir(DIR *d) {
    int fd=dirfd(d);bool fail=rt_hit("closedir");rt_closed(fd);
    int result=closedir(d);if(fail){errno=EINTR;return -1;}return result;
}
static inline int rt_close(int fd) {
    bool fail=rt_hit("close");rt_closed(fd);int result=close(fd);
    if(fail){errno=EINTR;return -1;}return result;
}
static inline ssize_t rt_read(int fd,void *p,size_t n) {
    bool fail=rt_hit("read");if(fail){if(!strcmp(rt_mode,"short"))return read(fd,p,n?n-1:0);
        if(!strcmp(rt_mode,"payload-mismatch")){
            ssize_t r=read(fd,p,n);assert(r==8256);uint8_t *b=p;b[64]^=1;
            memset(b+56,0,4);uint32_t crc=0xffffffff;
            for(size_t i=0;i<n;i++){crc^=b[i];for(unsigned j=0;j<8;j++)crc=(crc>>1)^((crc&1)?0xedb88320:0);}
            crc^=0xffffffff;for(unsigned i=0;i<4;i++)b[56+i]=(uint8_t)(crc>>(24-8*i));return r;
        }
        if(!strcmp(rt_mode,"corrupt")){ssize_t r=read(fd,p,n);if(r>0)((uint8_t*)p)[0]^=1;return r;}return -1;}
    return read(fd,p,n);
}
static inline ssize_t rt_write(int fd,const void *p,size_t n) {
    bool fail=rt_hit("write");if(fail){if(!strcmp(rt_mode,"short"))return write(fd,p,n?n-1:0);return -1;}
    return write(fd,p,n);
}
static inline int rt_fsync(int fd) {return rt_hit("fsync")?-1:fsync(fd);}
static inline int rt_linkat(int a,const char *x,int b,const char *y,int flags) {
    bool fail=rt_hit("linkat");rt_link_ran=false;
    if(fail&&strcmp(rt_mode,"post"))return -1;
    rt_link_ran=true;int result=linkat(a,x,b,y,flags);
    if(fail){assert(result==0);errno=EIO;return -1;}return result;
}
static inline int rt_renameat(int a,const char *x,int b,const char *y) {
    bool fail=rt_hit("renameat");rt_rename_ran=false;
    if(fail&&(!strcmp(rt_mode,"unchanged")||!strcmp(rt_mode,"uncertain"))){
        rt_rename_ran=true;int result=renameat(a,x,b,"absent-parent/disk.img");
        assert(result==-1&&errno==ENOENT);
        if(!strcmp(rt_mode,"uncertain"))errno=EIO;return result;
    }
    if(fail&&strcmp(rt_mode,"post"))return -1;
    rt_rename_ran=true;int result=renameat(a,x,b,y);
    if(fail){assert(result==0);errno=EIO;return -1;}return result;
}
static inline int rt_unlinkat(int dir,const char *name,int flags) {return rt_hit("unlinkat")?-1:unlinkat(dir,name,flags);}
static inline void *rt_malloc(size_t n) {
    if(rt_hit("malloc"))return NULL;
    void *p=malloc(n);if(p)rt_allocations++;return p;
}
static inline void rt_free(void *p) {if(p){assert(rt_allocations);rt_allocations--;}free(p);}
static inline int rt_random(uint8_t bytes[8]) {
    rt_random_calls++;if(rt_hit("random"))return -1;
    const char *value=getenv("RH_RANDOM_ID");
    if(value){assert(strlen(value)==16);for(unsigned i=0;i<8;i++){char byte[3]={value[i*2],value[i*2+1],0};bytes[i]=(uint8_t)strtoul(byte,NULL,16);}return 0;}
#if defined(__APPLE__)
    return getentropy(bytes,8);
#elif defined(__linux__)
    return getrandom(bytes,8,0)==8?0:-1;
#else
    errno=ENOSYS;return -1;
#endif
}
#define RH_OPENAT rt_openat
#define RH_FSTATAT rt_fstatat
#define RH_FSTAT rt_fstat
#define RH_MKDIRAT rt_mkdirat
#define RH_FDOPENDIR rt_fdopendir
#define RH_READDIR rt_readdir
#define RH_CLOSEDIR rt_closedir
#define RH_READ rt_read
#define RH_WRITE rt_write
#define RH_FSYNC rt_fsync
#define RH_CLOSE rt_close
#define RH_LINKAT rt_linkat
#define RH_RENAMEAT rt_renameat
#define RH_UNLINKAT rt_unlinkat
#define RH_MALLOC rt_malloc
#define RH_FREE rt_free
#define RH_RANDOM rt_random
#define RH_LINK_RAN() rt_link_ran
#define RH_RENAME_RAN() rt_rename_ran
#endif
