import {execFileSync} from "node:child_process";
import {cpSync, existsSync, mkdirSync, rmSync} from "node:fs";

const repos = [
  ["pdf", "abap-documents/abap-pdf", "2da8e22a8ec6964c1a43de7bfcec461f817df61f"],
  ["docx", "abap-documents/abap-docx", "c1decc02b323fcd4aa38780a7e1f3665ac2205ce"],
  ["core", "open-abap/open-abap-core", "b76f0dd483b250152f13ee047311e08a1d290a7a"],
  ["sap", "abapedia/steampunk-2305-api-intersect-702", "cf8ca6123601e503d6aa040e6f4dfe2d374904d6"]
];
rmSync("node/downport", {recursive: true, force: true});
cpSync("src", "node/downport", {recursive:true});
for (const [name, repo, sha] of repos) {
  const cwd = "deps/" + name;
  mkdirSync(cwd, {recursive:true});
  const git = (...args) => execFileSync("git", args, {cwd, encoding:"utf8"}).trim();
  if (!existsSync(cwd + "/.git")) git("init","-q");
  if ((!existsSync(cwd + "/src") ? "" : git("rev-parse","HEAD")) !== sha) {
    git("fetch","--depth=1","https://github.com/" + repo,sha);
    git("checkout","--detach",sha);
  }
  if (name === "pdf" || name === "docx")
    cpSync(cwd+"/src","node/downport/"+name,{recursive:true,
      filter: file => !file.endsWith("testclasses.abap") && !file.endsWith("package.devc.xml")});
}
