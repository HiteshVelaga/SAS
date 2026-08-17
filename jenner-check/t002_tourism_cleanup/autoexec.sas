/* cap input rows for the captured run */
options obs=100;
/* original script used libname data "&path" / libname outpath "&path2"
   against SAS Studio folders; point outpath at WORK so the bundle is
   self-contained (the source tables are built inline in script.sas) */
