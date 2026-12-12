Get-ChildItem -Path D:\RIVA.AI\POS\POS_FINAL -Recurse -Include server.js,app.js,index.html |
  Sort-Object LastWriteTime -Descending |
  Select-Object FullName, LastWriteTime, Length
