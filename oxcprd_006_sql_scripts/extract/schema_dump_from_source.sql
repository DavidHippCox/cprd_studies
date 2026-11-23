-- Authored by David Hippisley-Cox
-- project: aurum_oxcprd_006
-- analysis plan version: NA
/* sql-formatter-disable */
/*
#in powershell

#bin for source data 
$source_binDir = "$source_data_root\bin"

#output 
$project_Root = "filepath\data\mariadb-12.3.2-winx64\mariadb_project"
$outputFile = "$project_Root\project_schema.sql"

Set-Location $source_binDir

.\mariadb-dump.exe `
    --host=localhost `
    --user=root `
    --password `
    --no-data `
    --routines `
    --events `
    --databases project `
    --result-file="$outputFile"
*/
/* sql-formatter-enable */
