const esbuild = require("esbuild");
const path = require("path");

const args = process.argv.slice(2);
const watch = args.includes("--watch");
const deploy = args.includes("--deploy");

const options = {
  entryPoints: [path.resolve(__dirname, "js/app.js")],
  bundle: true,
  target: "es2017",
  outdir: path.resolve(__dirname, "../priv/static/assets"),
  external: ["/fonts/*", "/images/*"],
  sourcemap: !deploy,
  minify: deploy,
};

if (watch) {
  esbuild
    .context(options)
    .then((ctx) => {
      ctx.watch();
      console.log("Watching for changes...");
    });
} else {
  esbuild
    .build(options)
    .then(() => {
      console.log("Build complete!");
    })
    .catch(() => process.exit(1));
}
