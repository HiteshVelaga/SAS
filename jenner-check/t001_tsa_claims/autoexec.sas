/* cap input rows for the captured run */
options obs=100;
/* original script used libname tsa "&path" against a SAS Studio folder;
   point it at WORK so the bundle is self-contained */
libname tsa (work);
