# Installation and troubleshooting

## The short answer

``` r

install.packages(
  "tidymetr",
  repos = c("https://jmozez.r-universe.dev", "https://cloud.r-project.org")
)
```

This installs `tidymetr` and everything it needs as ready-made binaries
on Windows and macOS. No Rtools, no Xcode and no compiler are needed.
The second repository (CRAN) is listed so that dependencies come from
there as binaries too.

tidymetr is pure R: it has no C, C++ or Fortran code, so even a source
install of the package itself needs no compiler. Its dependencies
(`dplyr`, `ggplot2`, the tidymodels packages and so on) all come from
CRAN, which serves them as binaries for the current and previous R
release.

Then load it:

``` r

library(tidymetr)
```

## Which R versions get binaries

Binaries are built for the **current R release and the previous one**
(and R-devel). Older versions of R can still install the package, but R
must then build it from source, and that is where most problems start
(Rtools and Xcode errors, or dependencies that need a newer R).

`tidymetr` itself declares a minimum of R 4.1.0. In practice, use the
current R release or the one before it. Check what you have:

``` r

R.version.string
```

### Updating R

- **Windows:** download the installer from
  <https://cran.r-project.org/bin/windows/base/>, or run
  `install.packages("installr"); installr::updateR()` in R (not
  RStudio).
- **macOS:** download the installer from
  <https://cran.r-project.org/bin/macosx/>.
- **Any system:** the [rig](https://github.com/r-lib/rig) tool installs
  and switches between R versions.

After updating R, reinstall your packages. Packages are stored per R
minor version, so a new R starts with an empty library.

## Windows

- Use the
  [`install.packages()`](https://rdrr.io/r/utils/install.packages.html)
  line above. Rtools is **only** needed if you install from source (for
  example `remotes::install_github()`), and the Rtools version must
  match your R version
  (<https://cran.r-project.org/bin/windows/Rtools/>).
- If R says it needs to compile, you are probably on an older R than the
  binaries cover. Update R rather than installing Rtools.
- Restart R (Session \> Restart R in RStudio) before installing, so no
  package is loaded and locked.

## macOS

- Use the
  [`install.packages()`](https://rdrr.io/r/utils/install.packages.html)
  line above. It gives binaries for both Apple Silicon (M1 and later)
  and Intel Macs.
- Check you have the right build of R. Run `R.version$arch`: on an Apple
  Silicon Mac it should be `aarch64`. If it says `x86_64`, you installed
  the Intel build of R, which is slower and can be served the wrong
  binaries. Install the “arm64” R from CRAN.
- The Xcode command-line tools (`xcode-select --install`) and gfortran
  are needed **only** when building from source.

## Linux

- r-universe provides binaries for recent Ubuntu releases. On other
  distributions, or on older R, packages are built from source. tidymetr
  itself needs no compiler, but some of its dependencies do
  (`build-essential` on Debian and Ubuntu).
- The [Posit Public Package Manager](https://packagemanager.posit.co/)
  serves binaries for many distributions.

## Optional packages

Everything in tidymetr works with the packages installed above. A few
optional packages are used only for checks, examples and extra
integration:

- `metafor`: the test suite compares tidymetr’s estimates with it.
- `workflows` and `hardhat`: used when you fit
  [`meta_linear()`](https://tidymetr.in4metrix.dev/reference/meta_linear.md)
  inside a tidymodels workflow or pass case weights with
  [`hardhat::importance_weights()`](https://hardhat.tidymodels.org/reference/importance_weights.html).
- `knitr` and `rmarkdown`: needed only to build the articles.

None of them needs a compiler when installed from CRAN binaries:

``` r

install.packages(c("metafor", "workflows", "hardhat"))
```

## Common errors and fixes

**“package ‘tidymetr’ is not available for this version of R”** Your R
is too old (or too new) for the repository you are using. Update R, and
make sure you used the `repos = c(...)` line above, not just
`install.packages("tidymetr")`, because `tidymetr` is not on CRAN.

**“cannot remove prior installation of package …” or “Permission denied”
/ “lazy-load database … is corrupt”** The package is loaded in an open R
session, so its files are locked. Restart R, and run the install before
loading any packages. If it persists, close other R or RStudio windows,
then remove the stale lock folder named `00LOCK-<name>` inside your
library (find the folder with
[`.libPaths()`](https://rdrr.io/r/base/libPaths.html)).

**“installation of package … had non-zero exit status”** R tried to
build from source and failed. Scroll up in the console to the first real
error. Usually it means a compiler or system library is missing, or R is
too old for the binaries. Update R first, then retry the
[`install.packages()`](https://rdrr.io/r/utils/install.packages.html)
line above.

**“dependency … is not available”** Run the install line again and check
you did not leave out the CRAN entry. If you are behind a proxy, see the
next section.

**“HTTP error 403: API rate limit exceeded” (GitHub installs)** This
only happens with `remotes::install_github()`. Avoid it by using the
r-universe line above. If you must install from GitHub, create a free
personal access token and set it with `usethis::create_github_token()`
and `gitcreds::gitcreds_set()`.

**“Warning: package … was built under R version …”** This is only a
warning. The package works. Updating R removes it.

## Corporate or university networks and proxies

If downloads fail or time out, R may not be using your proxy. Set it
before installing:

``` r

Sys.setenv(http_proxy = "http://proxy.example.edu:8080",
           https_proxy = "http://proxy.example.edu:8080")
options(download.file.method = "libcurl")
```

Ask your IT office for the proxy address. If r-universe is blocked, ask
them to allow `jmozez.r-universe.dev` and `cloud.r-project.org`, or
download the file on another network and install it with
`install.packages("<file>", repos = NULL)`.

## Keeping packages up to date

Updating a package installs the new version over the old one, so there
is no need to uninstall anything first. To update everything you have
installed now:

``` r

update.packages(ask = FALSE)
```

With tidyvisor installed, this one line turns on a weekly automatic
check:

``` r

tidyvisor::tv_update(auto = TRUE)
```

It asks first, then adds a short, clearly marked block to your
`.Rprofile`. From then on, once a week when you start R, your packages
are updated. To turn it off again:

``` r

tidyvisor::tv_update(auto = FALSE)
```

To update now and see which packages changed, run
`tidyvisor::tv_update()`.

If you do not use tidyvisor, you can add the same block yourself. Open
your `.Rprofile` with `usethis::edit_r_profile()`, or edit the file
`~/.Rprofile` in any text editor, and paste in:

``` r

# >>> tidyvisor automatic package updates >>>
options(repos = c(
  jmozez = "https://jmozez.r-universe.dev",
  CRAN = "https://cloud.r-project.org"
))
local({
  stamp <- file.path(tools::R_user_dir("tidyvisor", "cache"), "last-update")
  due <- !file.exists(stamp) ||
    difftime(Sys.time(), file.mtime(stamp), units = "days") > 7
  if (interactive() && due) {
    message("Checking for package updates (once a week)...")
    try(utils::update.packages(ask = FALSE, checkBuilt = TRUE), silent = TRUE)
    dir.create(dirname(stamp), recursive = TRUE, showWarnings = FALSE)
    file.create(stamp)
  }
})
# <<< tidyvisor automatic package updates <<<
```

Save the file and restart R. To turn it off, delete the lines from the
first marker comment to the last one.

On Windows, R cannot update a package that is loaded in the current
session, and may say it cannot remove or replace it. Restart R (or
RStudio), do not load any packages, and run the update again.

## Reporting a problem

Open an issue at <https://github.com/jmozez/tidymetr/issues> and
include:

1.  The exact command you ran.
2.  The full error message (copy all of it from the console).
3.  The output of:

``` r

sessionInfo()
.libPaths()
packageVersion("tidymetr")
```

4.  Your operating system and whether you use RStudio.

Run the checklist yourself first: Is R up to date? Did you restart R
before installing? Did you use both repositories in `repos`?
