## Comments from Maintainer

- This is an update to underlying JS library (canvasXpress) with support for new charts

---  

## Test environments


RStudio Server (ubuntu 20.04)  

* R 4.5.3

CircleCI

* R 4.0.5
* R 4.3.3
* R 4.4.3
* R Latest

WinBuilder

* devtools::check_win_devel()  
* devtools::check_win_release()  


RHub (v2)

rhub::rhub_check(branch    = "cran", 
                 platforms = c("ubuntu-next", "ubuntu-release", "atlas", 
                               "linux", "macos-arm64", "windows"))

---  

## R CMD check results


```
devtools::check()  

0 errors ✓ | 0 warnings ✓ | 0 notes ✓
```

---  

## Reverse dependencies

* canvasXpress.data
* DGEobj.utils
* periscope
* MAFDash

```
> revdepcheck::cran_revdeps('canvasXpress', bioc = T)
[1] "canvasXpressDashboards" "dbparser"               "DGEobj.utils"           "MAFDash"               
[5] "periscope"              "periscope2" 
```

```
> revdepcheck:: revdep_report_cran()
## revdepcheck results

We checked 6 reverse dependencies (5 from CRAN + 1 from Bioconductor), comparing R CMD check results across CRAN and dev versions of this package.

 * We saw 0 new problems
 * We failed to check 0 packages
```
