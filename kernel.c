typedef unsigned U;
extern U allow(U,U,U,U), tick(U,U), migrate(U,U,U), handoff(U,U), probe(void);
static inline void out(U port, unsigned char c) {
    __asm__ volatile("outb %0,%w1"::"a"(c),"Nd"(port));
}
static unsigned char in(U port) {
    unsigned char c;
    __asm__ volatile("inb %w1,%0":"=a"(c):"Nd"(port));
    return c;
}
static void print(const char *s) {
    while (*s) {
        while (!(in(0x3fd)&32)) {}
        out(0x3f8,*s++);
    }
}
static void check(U ok, const char *label) {
    print(ok ? "PASS " : "FAIL ");
    print(label);
    print("\r\n");
    if (!ok) {
        out(0xf4,2);
        for (;;) __asm__ volatile("hlt");
    }
}
static U v1(U n) { return tick(n,1); }
static U v2(U n) { return tick(n,2); }
struct service { U state, version; U (*advance)(U); };
static U points(struct service *s) { return s->state / s->version; }
static U update(struct service *s, U ticket, U epoch, U abi, U healthy) {
    if (!allow(2,2,ticket,epoch) || s->version != 1) return 0;
    struct service candidate = {migrate(points(s),abi,healthy),2,v2};
    if (!candidate.state || points(&candidate)!=points(s)) return 0;
    *s=candidate; // single CPU, interrupts disabled, no concurrent readers
    return 1;
}
static U request(struct service *s, U role, U op) {
    if (!allow(role,op,0,0)) return 0;
    if (op==1) s->state=s->advance(s->state);
    else if (op==3) s->state=999;
    else return 0;
    return 1;
}
void kernel(void) {
    out(0x3fb,128); out(0x3f8,1); out(0x3f9,0); out(0x3fb,3);
    print("Tasia Kernel 0.1.0 | x86_64 | Blood policy\r\n");
    check(probe()==1,"CPU rejected kernel text write");
    struct service score={41,1,v1};
    check(request(&score,1,1) && points(&score)==42,"v1 request applied");
    U epoch=1;
    check(!request(&score,1,3) && points(&score)==42,"direct score edit denied");
    check(!request(&score,99,1),"unknown role denied");
    check(!update(&score,1,epoch,2,1),"ABI mismatch rejected");
    check(!update(&score,1,epoch,1,0) && score.version==1 && points(&score)==42,
          "failed candidate left v1 active");
    check(handoff(epoch,0)==1,"unready manager refused");
    epoch=handoff(epoch,1);
    check(epoch==2 && !update(&score,1,epoch,1,1),"stale manager fenced");
    check(update(&score,2,epoch,1,1) && score.state==84 && score.advance==v2,"v2 migration preserved 42 points");
    check(request(&score,1,1) && points(&score)==43,"request 43 applied");
    print("TK SELFTEST PASS\r\n");
    out(0xf4,1);
}
