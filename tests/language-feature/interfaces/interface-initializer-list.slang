// Initializer lists stay valid for interface-typed values and fields when
// every interface value gets a concrete type, either from the list or from a
// field initializer.

//TEST(compute):COMPARE_COMPUTE(filecheck-buffer=CHECK):-cpu -output-using-type
//TEST(compute):COMPARE_COMPUTE(filecheck-buffer=CHECK):-vk -output-using-type

//TEST_INPUT:ubuffer(data=[0 0 0 0 0 0], stride=4):out,name=outputBuffer
RWStructuredBuffer<int> outputBuffer;

interface IFoo
{
    int get();
}

//TEST_INPUT: type_conformance Small:IFoo = 0
struct Small : IFoo
{
    int v;
    int get() { return v; }
}

//TEST_INPUT: type_conformance Large:IFoo = 1
struct Large : IFoo
{
    int v;
    int get() { return v * 10; }
}

IFoo pick(int i, int v)
{
    if (i == 0)
        return Small(v);
    return Large(v);
}

struct Aggregate
{
    int x;
    IFoo foo;
}

struct WithFieldInit
{
    int x;
    IFoo foo = Small(3);
}

struct Outer
{
    WithFieldInit inner;
    int y;
}

[numthreads(1, 1, 1)]
void computeMain(int3 tid: SV_DispatchThreadID)
{
    int sel = tid.x;

    IFoo fromList = { pick(sel, 1) };
    Aggregate agg = { 4, pick(sel + 1, 2) };
    WithFieldInit withInit = {};
    WithFieldInit partial = { 5 };
    Outer outer = {};
    IFoo arr[2] = { pick(sel, 6), pick(sel + 1, 7) };

    outputBuffer[0] = fromList.get();
    outputBuffer[1] = agg.x + agg.foo.get();
    outputBuffer[2] = withInit.x + withInit.foo.get();
    outputBuffer[3] = partial.x + partial.foo.get();
    outputBuffer[4] = outer.inner.foo.get() + outer.y;
    outputBuffer[5] = arr[0].get() + arr[1].get();
}

// CHECK: 1
// CHECK-NEXT: 24
// CHECK-NEXT: 3
// CHECK-NEXT: 8
// CHECK-NEXT: 3
// CHECK-NEXT: 76
