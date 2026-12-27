#!/bin/sh
# Fügt src/*.js in src/shell.html ein und schreibt index.html
cd "$(dirname "$0")" && node -e '
const fs=require("fs"),js=fs.readdirSync("src").filter(f=>f.endsWith(".js")).sort().map(f=>fs.readFileSync("src/"+f,"utf8")).join("\n");
fs.writeFileSync("index.html",fs.readFileSync("src/shell.html","utf8").replace("/*JS*/",()=>js));console.log("index.html",fs.statSync("index.html").size)'
