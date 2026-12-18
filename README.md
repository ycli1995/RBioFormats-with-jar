# R interface to Bio-Formats

*RBioFormats* is an R package which provides an interface to the OME [Bio-Formats](https://github.com/ome/bioformats) Java library. It facilitates reading of proprietary image data and metadata in R.

## Modifications in this fork

This repository is a fork of the Bioconductor release of *RBioFormats* 1.14.0 (upstream commit `35be69a`, Bioconductor 3.24). The original package downloads the Bio-Formats Java library from `downloads.openmicroscopy.org` the first time it is loaded, which fails on machines without internet access such as cluster compute nodes. This fork bundles the Java library with the package, so `library(RBioFormats)` works fully offline.

All credit for the original package goes to Andrzej Oleś and the [upstream project](https://github.com/aoles/RBioFormats).

### Bundled Java library

- `inst/java/bioformats_package_7.3.0.jar` (43 MB) ships with the package; `R CMD INSTALL` places it into the `java/` directory of the installed package.
- Removed `.get_bioformats()` and `.bioformats_jar_url()`, i.e. the download-on-first-load logic together with its `timeout` handling and the "Failed to download Bio-Formats Java library" error.
- `.bioformats_jar_dst()` takes a `jar_dir` argument and resolves the jar inside the package (`inst/java` for a source tree, `java` for an installed package) instead of the user cache directory reported by `tools::R_user_dir("RBioFormats", "cache")`.
- `.bioformats_jar()` returns the bundled `bioformats_package_<version>.jar` matching the `BioFormats` field of `DESCRIPTION`, and falls back to any other `bioformats_package*.jar` when that field and the file name are out of sync.

### Package location and load time

- `.onLoad()` now distinguishes a source tree from an installed package by testing for `inst/java`, rather than comparing `getwd()` with `file.path(lib, pkg)`; this keeps `devtools::load_all()` and `devtools::document()` working.
- New `.pkg_dir()` resolves the package directory from the namespace path first, then from `lib`/`pkg`, then from the working directory. This is needed because a development checkout may live in a directory whose name differs from the package name, as is the case here with `RBioFormats-with-jar`.

### Documentation

- Roxygen2 upgraded from 7.2.3 to 8.1.0, so `NAMESPACE` and the `.Rd` files were regenerated: `importFrom` blocks are reformatted, `R/RBioFormats.R` uses the `"_PACKAGE"` sentinel instead of `@docType package`, and the shared `@template` snippets now live in `man-roxygen/`.
- `README.md` itself only gains this section.

### Left unchanged

- The R code for reading and writing images and metadata (`read.image`, `read.metadata`, `write.image`, `read.omexml`, `AnnotatedImage`, `ImageMetadata`), the Java sources under `java/`, `tests/` and the vignette are untouched. Java (>= 1.7) and *rJava* are still required.

## Installation

First, make sure you have [JDK](http://www.oracle.com/technetwork/java/javase/downloads/index.html) 1.8 or higher installed.
Install this fork with `BiocManager`, which also resolves the dependency on the Bioconductor package *[EBImage](http://bioconductor.org/packages/EBImage)*:

```r
if (!require("BiocManager", quietly=TRUE)) install.packages("BiocManager")
BiocManager::install("ycli1995/RBioFormats-with-jar")
```

To install from a local checkout or from the built tarball instead:

```sh
R CMD build RBioFormats-with-jar
R CMD INSTALL RBioFormats_1.14.0.tar.gz
```

Because the Bio-Formats Java library is part of the package sources, no file is downloaded when the package is loaded.

### Mac OS X

Mac OS comes with a legacy Apple Java 6. In order to use *RBioFormats*, you will need to update your Java installation to a newer version provided by Oracle.

1. Install [Oracle JDK](http://www.oracle.com/technetwork/java/javase/downloads/index.html).

2. Update R Java configuration by executing from the command line (you might have to run it as a super user by prepending `sudo` depending on your installation).
```
R CMD javareconf
```

3. Re-install *rJava* from sources in order to properly link to the non-system
Java installation.
```r
install.packages("rJava", type="source")
```

You can verify your configuration by running the following commands. This should return the Java version string corresponding to the one downloaded and installed in step 1.

```r
library(rJava)
.jinit()
.jcall("java/lang/System", "S", "getProperty", "java.runtime.version")
## [1] "1.8.0_112-b16" 
```

## Documentation

To get started with using *RBioFormats* have a look at the package vignette.

### FAQ

See my [answers on Stack Overflow](http://stackoverflow.com/search?q=user:A2792099+rbioformats) for solutions to some common and less common questions.

### Caveats

#### The `java.lang.OutOfMemoryError` error

If you get the `java.lang.OutOfMemoryError: Java heap space` error, try increasing the maximum heap size by supplying the -Xmx parameter before the Java Virtual Machine is initialized. For example, use

```r
options( java.parameters = "-Xmx4g" )
library( "RBioFormats" )
```

to override the default setting and assign 4 gigabytes of heap space to the Java environment.

Information about the current Java heap space limit can be retrieved by `checkJavaMemory()`.

#### Use with BiocParallel

Each R process needs a separate JVM instance. For this, load the package in the parallelized function, e.g.,

```r
bplapply (files, function(f) {
  library(RBioFormats)
  ...
})
```
