// Cross-program call to a library function whose name contains an
// underscore: inner = util_lib.aleo/add_one(3) = 4.
import util_lib.aleo;

program program_imports_underscore_test.aleo {
    transition compute() -> u32 {
        let inner: u32 = util_lib.aleo/add_one(3u32);
        return inner;
    }

    transition main() -> u32 {
        return compute();
    }
}
