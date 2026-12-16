// `-zero-initialize` fills declarations that have no initializer with zeros,
// but a zero value of interface type does not refer to any conforming type.

//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK): -zero-initialize

interface IFoo
{
    int get();
}

struct Impl : IFoo
{
    int v;
    int get() { return v; }
}

struct Aggregate
{
    int x;
    IFoo foo;
/*CHECK:
    ^^^^ -zero-initialize fills a value of interface type 'IFoo' with zeros
    ^^^^ a zero value does not refer to any type that conforms to 'IFoo'
*/
}

struct Holder : IDefaultInitializable
{
    IFoo foo;
/*CHECK:
    ^^^^ -zero-initialize fills a value of interface type 'IFoo' with zeros
    ^^^^ a zero value does not refer to any type that conforms to 'IFoo'
*/
}

int test()
{
    IFoo foo;
/*CHECK:
    ^^^^ -zero-initialize fills a value of interface type 'IFoo' with zeros
    ^^^^ a zero value does not refer to any type that conforms to 'IFoo'
*/
    Aggregate agg;
/*CHECK:
    ^^^^^^^^^ -zero-initialize fills a value of interface type 'IFoo' with zeros
    ^^^^^^^^^ a zero value does not refer to any type that conforms to 'IFoo'
*/
    Impl impl;
    foo = impl;
    agg.foo = impl;
    return foo.get() + agg.x + agg.foo.get();
}
