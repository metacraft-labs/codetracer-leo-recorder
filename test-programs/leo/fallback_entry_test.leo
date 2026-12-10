// Helper functions only: no `main` and no `transition`. The structured
// dispatch finds no entry point here, so the recorder's legacy fallback
// chooses the function the trace starts in. Recording this program must
// always give the same trace, starting in `alpha`, the first function
// declared.

program fallback_entry_test.aleo {
    function alpha() -> u32 {
        let a: u32 = 1u32;
        return a;
    }

    function bravo() -> u32 {
        let b: u32 = 2u32;
        return b;
    }

    function charlie() -> u32 {
        let c: u32 = 3u32;
        return c;
    }

    function delta() -> u32 {
        let d: u32 = 4u32;
        return d;
    }

    function echo() -> u32 {
        let e: u32 = 5u32;
        return e;
    }

    function foxtrot() -> u32 {
        let f: u32 = 6u32;
        return f;
    }

    function golf() -> u32 {
        let g: u32 = 7u32;
        return g;
    }

    function hotel() -> u32 {
        let h: u32 = 8u32;
        return h;
    }
}
