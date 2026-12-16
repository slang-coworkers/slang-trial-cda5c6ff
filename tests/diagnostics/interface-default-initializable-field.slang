// A type that conforms to `IDefaultInitializable` promises a default value for
// every field, but an interface-typed field has none.

//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK):

interface IFoo
{
    int get();
}

struct Impl : IFoo
{
    int v;
    int get() { return v; }
}

struct Holder : IDefaultInitializable
{
    IFoo foo;
/*CHECK:
    ^^^^ cannot default-initialize a value of interface type 'IFoo'
    ^^^^ interface type 'IFoo' has no default value
*/
}

struct Aggregate
{
    int x;
    IFoo foo;
//CHECK: ^^^ field 'foo' has no initializer
}

struct HoldsAggregate : IDefaultInitializable
{
    Aggregate inner;
/*CHECK:
    ^^^^^^^^^ cannot default-initialize a value of interface type 'IFoo'
    ^^^^^^^^^ interface type 'IFoo' has no default value
*/
}

// `Holder` already reports its field; its default constructor initializes the
// rest.
struct HoldsHolder : IDefaultInitializable
{
    Holder holder;
}

struct WithFieldInit : IDefaultInitializable
{
    IFoo foo = Impl(1);
}

int test()
{
    WithFieldInit withFieldInit;
    return withFieldInit.foo.get();
}
