// Tool dependencies can live outside this repo via UFF_TOOLS_ROOT.
const fs = require('fs');
const path = require('path');
const {pathToFileURL} = require('url');

(async () => {
  const root = process.env.UFF_TOOLS_ROOT || path.join(__dirname, 'node_modules');
  const {NodeIO} = await import(pathToFileURL(path.join(root,'@gltf-transform/core/dist/index.js')));
  const {dedup, prune} = await import(pathToFileURL(path.join(root,'@gltf-transform/functions/dist/index.js')));
  const validator = require(path.join(root,'gltf-validator'));
  const io = new NodeIO();
  const catalog = JSON.parse(fs.readFileSync(path.join(__dirname,'../levels-catalog.json')));
  let errors = 0, warnings = 0, count = 0;
  for (const level of catalog) {
    const base = path.join(__dirname, '..', level.folder);
    const files = [];
    for (const name of fs.readdirSync(path.join(base,'glb')).filter(n => n.endsWith('.glb')).sort()) {
      const file = path.join(base,'glb',name);
      const before = fs.statSync(file).size;
      const document = await io.read(file);
      await document.transform(dedup(),prune());
      await io.write(file,document);
      const result = await validator.validateBytes(new Uint8Array(fs.readFileSync(file)), {uri:name,maxIssues:20});
      errors += result.issues.numErrors;
      warnings += result.issues.numWarnings;
      count++;
      files.push({file:name,bytes:fs.statSync(file).size,originalBytes:before,errors:result.issues.numErrors,warnings:result.issues.numWarnings,messages:result.issues.messages});
    }
    fs.writeFileSync(path.join(base,'validation.json'),JSON.stringify({validator:'Khronos glTF Validator',optimization:'glTF Transform 4.5.1 dedup + prune',files},null,2));
    console.log(level.folder,files.length,'GLBs',files.reduce((n,f)=>n+f.errors,0),'errors');
  }
  console.log('TOTAL',count,'GLBs;',errors,'errors;',warnings,'warnings');
  if (errors || warnings) process.exitCode = 1;
})().catch(e => {console.error(e);process.exitCode=1;});
