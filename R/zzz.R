.onAttach <- function(lib, pkg) {
  msg <- sprintf("BioFormats library version %s", BioFormats.version())
  packageStartupMessage(msg)
}

.onLoad <- function(lib, pkg) {
  pkg_dir <- .pkg_dir(lib, pkg)

  ## the jars are kept in inst/java within a source package directory, but in
  ## java within an installed package (this workaround is needed, e.g., to run
  ## devtools::load_all or devtools::document)
  src_dir <- file.path(pkg_dir, "inst", "java")
  installed <- !dir.exists(src_dir)

  jar_dir <-
    if (installed)
      file.path(pkg_dir, "java")
    else
      src_dir

  bf_ver <- read.dcf(file.path(pkg_dir, "DESCRIPTION"), "BioFormats")

  ## the Bio-Formats Java library is shipped with the package, no download
  bf_jar <- .bioformats_jar(bf_ver, jar_dir)

  jars =
    if (installed)
      ""
    else
      list.files(jar_dir, pattern = ".*\\.jar", full.names = TRUE)

  .jpackage(pkg, lib.loc = lib, morePaths = c(jars, bf_jar))

  .init_formattools()
}

## Locate the package directory
## The namespace path is used first, because a development checkout may live in
## a directory whose name differs from the package name (e.g. a
## 'RBioFormats-with-jar' clone), in which case file.path(lib, pkg) is bogus
.pkg_dir <- function(lib, pkg){
  candidates <- c(
    tryCatch(getNamespaceInfo(asNamespace(pkg), "path"), error = function(e) ""),
    file.path(lib, pkg),
    getwd()
  )

  for (dir in candidates) {
    if ( nzchar(dir) && file.exists(file.path(dir, "DESCRIPTION")) )
      return(dir)
  }

  stop(
    sprintf("cannot locate the DESCRIPTION file of package '%s'; tried: %s",
            pkg, paste(candidates, collapse = ", ")),
    call.=FALSE)
}

## Locate the Bio-Formats Java library bundled in the package java directory
.bioformats_jar <- function(ver, jar_dir){
  bf_jar <- .bioformats_jar_dst(ver, jar_dir)

  if ( file.exists(bf_jar) )
    return(bf_jar)

  ## fall back to any bundled Bio-Formats jar, in case the version recorded in
  ## DESCRIPTION is out of sync with the bundled file name
  candidates <- list.files(jar_dir, pattern = "^bioformats_package.*\\.jar$",
                           full.names = TRUE)

  if ( !length(candidates) )
    stop(
      sprintf("Bio-Formats Java library not found in '%s'.\n  The jar is expected to be bundled with the package; reinstall the package to restore it.", jar_dir),
      call.=FALSE)

  candidates[[1L]]
}

.bioformats_jar_dst <- function(ver, jar_dir = "java") {
  jar_filename <- sprintf("bioformats_package_%s.jar", ver)
  file.path(jar_dir, jar_filename)
}

.init_formattools <- function() {
  FormatTools <- J("loci.formats.FormatTools")
  package_environment <- parent.env(environment())
  assign("FormatTools", FormatTools, envir = package_environment)
}
