#pragma once
#include <string.h>
#import "DragonProbe.h"

// The game writes anonymous, fixed-column samples. No paths, thread names,
// stack strings or wall-clock dates are copied to exported JSON.
@interface DragonTraceReader : NSObject
@property(nonatomic,copy) NSString *root;
@property(nonatomic) long long token;
@property(nonatomic) double offsetMS;
@property(nonatomic) off_t cursor;
@end
@implementation DragonTraceReader
- (void)stop {
    if(self.token)[NSFileManager.defaultManager removeItemAtPath:
        [self.root stringByAppendingPathComponent:@"active"] error:NULL];
    self.token=0;
}
- (void)startAt:(uint64_t)origin {
    [self stop];
    self.root=DragonProbeDirectory();
    if(!self.root)return;
    self.token=1+arc4random_uniform(2147483646U);
    double ms=(clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW)-origin)/1e6;
    self.offsetMS=NSDate.date.timeIntervalSince1970*1000-ms;
    NSString *file=[self.root stringByAppendingPathComponent:@"samples"];
    self.cursor=(off_t)[[NSFileManager.defaultManager attributesOfItemAtPath:file error:NULL] fileSize];
    if(![[@(self.token) stringValue] writeToFile:[self.root stringByAppendingPathComponent:@"active"]
            atomically:YES encoding:NSASCIIStringEncoding error:NULL])self.token=0;
}
- (NSArray *)takeUntil:(double)endMS {
    if(!self.token)return @[];
    // Invalidate this segment if wall time no longer maps to the monotonic clock.
    if(fabs((NSDate.date.timeIntervalSince1970*1000-self.offsetMS)-endMS)>100){
        [self stop];return @[];
    }
    NSString *path=[self.root stringByAppendingPathComponent:@"samples"];
    int fd=open(path.fileSystemRepresentation,O_RDONLY|O_NOFOLLOW|O_NONBLOCK);
    if(fd<0)return @[];
    char data[8193];
    struct stat st;
    ssize_t n=-1;
    if(fstat(fd,&st)==0 && S_ISREG(st.st_mode) && st.st_size<=4198400)
        n=pread(fd,data,sizeof(data)-1,self.cursor);
    close(fd);
    if(n<=0)return @[];
    data[n]=0;
    NSMutableArray *points=[NSMutableArray array];
    char *p=data;
    while(p<data+n && points.count<128){
        char *last=memchr(p,'\n',(size_t)(data+n-p));
        if(!last)break;
        *last=0;
        long long v[7]={0};
        BOOL valid=YES;
        for(int i=0;i<7;i++){
            char *next=NULL;
            v[i]=strtoll(p,&next,10);
            if(next==p || (i==6 ? next!=last : *next!=',')){valid=NO;break;}
            p=next+1;
        }
        p=last+1;
        if(!valid || v[0]!=self.token)continue;
        double at=v[1]-self.offsetMS;
        if(at<0 || at>endMS+2 || v[2]<-1 || v[2]>255 || v[3]<-1 || v[3]>255)continue;
        for(int i=4;i<7;i++)if(v[i]<-1 || v[i]>9007199254740991LL)valid=NO;
        if(valid)[points addObject:@[@(at),@(v[2]),@(v[3]),@(v[4]),@(v[5]),@(v[6])]];
    }
    self.cursor+=p-data;
    return [points copy];
}
@end
