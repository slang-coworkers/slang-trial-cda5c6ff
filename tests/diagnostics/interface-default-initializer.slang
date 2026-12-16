// A value of interface type has no default: its concrete type is not known
// when it is created. Every way of asking for a default value of an interface
// type must be diagnosed in the front end.

//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK):
// `-zero-initialize` also warns about the declarations it fills with zeros
// (tests/diagnostics/zero-initialize-interface.slang).
//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK,non-exhaustive): -zero-initialize

// Slang 2026 has no default argument for an interface-typed parameter of a
// synthesized constructor, so it also reports the failed constructor call.
//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK,non-exhaustive): -std 2026

interface IFoo
{
    int get();
}

struct Impl : IFoo
{
    int v;
    int get() { return v; }
}

Impl makeImpl(int v)
{
    Impl impl;
    impl.v = v;
    return impl;
}

struct WithEmptyFieldInit
{
    int x;
    // Reported twice: the initializer is checked for the field and again as
    // the default argument of the synthesized constructor.
    IFoo foo = {};
//CHECK:       ^ cannot default-initialize a value of interface type 'IFoo'
//CHECK:       ^ interface type 'IFoo' has no default value
//CHECK:       ^ cannot default-initialize a value of interface type 'IFoo'
//CHECK:       ^ interface type 'IFoo' has no default value
}

struct Aggregate
{
    int x;
    IFoo foo;
//CHECK: ^^^ field 'foo' has no initializer
//CHECK: ^^^ field 'foo' has no initializer
//CHECK: ^^^ field 'foo' has no initializer
}

struct Outer
{
    Aggregate inner;
    int y;
}

struct WithFieldInit
{
    int x;
    IFoo foo = makeImpl(3);
}

int useDefaultArg(IFoo f = {})
//CHECK:                   ^ cannot default-initialize a value of interface type 'IFoo'
//CHECK:                   ^ interface type 'IFoo' has no default value
{
    return f.get();
}

IFoo returnEmpty()
{
    return {};
//CHECK:   ^ cannot default-initialize a value of interface type 'IFoo'
//CHECK:   ^ interface type 'IFoo' has no default value
}

int sizedByGenericParam<let N : int>()
{
    IFoo arr[N] = {};
//CHECK:          ^ cannot default-initialize a value of interface type 'IFoo'
//CHECK:          ^ interface type 'IFoo' has no default value
    return arr[0].get();
}

int test()
{
    IFoo foo = {};
//CHECK:       ^ cannot default-initialize a value of interface type 'IFoo'
//CHECK:       ^ interface type 'IFoo' has no default value

    IFoo ctorFoo = IFoo();
//CHECK:               ^ cannot default-initialize a value of interface type 'IFoo'
//CHECK:               ^ interface type 'IFoo' has no default value
//CHECK:           ^^^^ expected a function
//CHECK:           ^^^^ expected a function, got 'typeof(IFoo)'

    Aggregate agg = {};
//CHECK:            ^ cannot default-initialize a value of interface type 'IFoo'
//CHECK:            ^ interface type 'IFoo' has no default value

    Aggregate partialAgg = { 1 };
//CHECK:                   ^ cannot default-initialize a value of interface type 'IFoo'
//CHECK:                   ^ interface type 'IFoo' has no default value

    Outer outer = {};
//CHECK:          ^ cannot default-initialize a value of interface type 'IFoo'
//CHECK:          ^ interface type 'IFoo' has no default value

    IFoo arr[2] = { makeImpl(1) };
//CHECK:          ^ cannot default-initialize a value of interface type 'IFoo'
//CHECK:          ^ interface type 'IFoo' has no default value

    // Uninitialized declarations and initializers that give every interface
    // value a concrete type are valid.
    IFoo uninitialized;
    IFoo fromList = { makeImpl(1) };
    Aggregate fullAgg = { 1, makeImpl(2) };
    WithFieldInit withFieldInit = {};
    IFoo fullArr[2] = { makeImpl(1), makeImpl(2) };
    uninitialized = fromList;
    return uninitialized.get() + fullAgg.foo.get() + withFieldInit.foo.get() + fullArr[1].get();
}
