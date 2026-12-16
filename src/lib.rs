//! Build-time integration for the `@iwmeiui` Slint library.
//!
//! Add this crate to your application's build dependencies.
//! In build.rs, call [`compile`] with the root of your UI, then import
//! components directly: `import { Theme, PillButton } from "@iwmeiui";`.

use std::path::{Path, PathBuf};

/// Absolute path to the library's single-file Slint entry point.
/// Use with a custom Slint compiler configuration for additional libraries.
pub fn library_path() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).join("ui/iwmeiui.slint")
}

/// A normal Slint configuration with the `@iwmeiui` import and embedded SVGs.
/// For an application with multiple component libraries, include [`library_path`]
/// under the key `"iwmeiui"` in your own `with_library_paths` map instead.
pub fn compiler_config() -> slint_build::CompilerConfiguration {
    let libraries = std::collections::HashMap::from([("iwmeiui".to_owned(), library_path())]);
    slint_build::CompilerConfiguration::new()
        .with_library_paths(libraries)
        .embed_resources(slint_build::EmbedResourcesKind::EmbedFiles)
}

/// Compile the app's root Slint file from its Cargo build script. No source tree
/// or external image directory is required at runtime.
pub fn compile(path: impl AsRef<Path>) -> Result<(), slint_build::CompileError> {
    slint_build::compile_with_config(path, compiler_config())
}
