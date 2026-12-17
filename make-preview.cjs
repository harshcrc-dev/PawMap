// Run with TypeScript available (npm install --no-save typescript) and React UMD files supplied.
const fs=require('fs'),path=require('path');
const ts=require(process.env.TYPESCRIPT_PATH||'typescript');
const src=fs.readFileSync(path.join(__dirname,'src/main.jsx'),'utf8').replace(/^import .*;\n/gm,'').replace(/import\.meta\.env\.VITE_[A-Z0-9_]+/g,'undefined');
const data=fs.readFileSync(path.join(__dirname,'src/data.js'),'utf8').replace('export const','const');
const compiled=ts.transpileModule('const {useState,useEffect,useMemo,useRef,useLayoutEffect}=React;\n'+data+'\n'+src,{compilerOptions:{jsx:ts.JsxEmit.React,target:ts.ScriptTarget.ES2020,module:ts.ModuleKind.None},reportDiagnostics:true});
if(compiled.diagnostics.length)throw Error(compiled.diagnostics.map(d=>ts.flattenDiagnosticMessageText(d.messageText,'\n')).join('\n'));
const runtime=process.env.REACT_UMD_DIR;
if(!runtime)throw Error('Set REACT_UMD_DIR to a folder containing react.production.min.js and react-dom.production.min.js.');
const react=fs.readFileSync(path.join(runtime,'react.production.min.js'),'utf8'),dom=fs.readFileSync(path.join(runtime,'react-dom.production.min.js'),'utf8');
const css=fs.readFileSync(path.join(__dirname,'src/style.css'),'utf8');
const out='<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>PawMap — A kinder Bengaluru</title><style>'+css+'</style></head><body><div id="root"></div><script>'+react+'\n</script><script>'+dom+'\n</script><script>'+compiled.outputText.replace(/<\/script/gi,'<\\/script')+'</script></body></html>';
fs.writeFileSync(path.join(__dirname,'preview.html'),out);
