import { existsSync } from 'node:fs';
import { createRequire } from 'node:module';
import { dirname, isAbsolute, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const projectRoot = dirname(dirname(fileURLToPath(import.meta.url)));
const sourceArgument = process.argv[2];
if (!sourceArgument || !isAbsolute(sourceArgument)) {
  throw new Error('Indica la ruta absoluta de incluweb-widget: npm run build:incluweb -- "D:\\universidad\\calidad\\incluweb-widget"');
}
const source = resolve(sourceArgument);
if (!existsSync(join(source, 'src', 'main.ts'))) {
  throw new Error('La carpeta indicada no contiene src/main.ts de Incluweb.');
}
// Use the widget's own installed build dependencies. The Angular application
// only needs the resulting self-contained asset at runtime and during builds.
const widgetRequire = createRequire(join(source, 'package.json'));
const { build } = await import(pathToFileURL(widgetRequire.resolve('vite')).href);
await build({
  configFile: false,
  root: source,
  cacheDir: join(projectRoot, 'tmp', 'incluweb-vite'),
  publicDir: false,
  resolve: {
    alias: {
      incluweb: join(source, 'src').replaceAll('\\', '/'),
      '@fontsource': join(source, 'node_modules', '@fontsource').replaceAll('\\', '/'),
    },
  },
  build: {
    outDir: join(projectRoot, 'frontend', 'public', 'vendor', 'incluweb'),
    emptyOutDir: false,
    target: 'es2020',
    lib: {
      entry: join(projectRoot, 'tools', 'incluweb-local.js'),
      name: 'IncluwebLocal',
      formats: ['iife'],
      fileName: () => 'widget.js',
    },
  },
});
