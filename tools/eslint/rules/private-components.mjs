// local/private-components: nothing imports from a component's components/ folder from outside it (.agents/rules/components.md, "Nested folders are private").
//
// Resolves ./ and ../ against the importing file and @/ against the nearest ancestor folder
// named src; any other specifier is ignored. A private folder is a path segment components
// whose parent is not src; its owner is the folder that holds it. An
// import, a re-export or a dynamic import() is reported as private when the importing file
// sits outside the owner of a private folder on the imported path.

import { dirname, resolve, sep } from 'node:path';

function srcFolder(file) {
  const parts = file.split(sep);
  const index = parts.lastIndexOf('src', parts.length - 2);
  return index === -1 ? undefined : parts.slice(0, index + 1).join(sep);
}

function resolveSpecifier(file, specifier) {
  if (specifier.startsWith('./') || specifier.startsWith('../')) {
    return resolve(dirname(file), specifier);
  }
  if (specifier.startsWith('@/')) {
    const src = srcFolder(file);
    return src ? resolve(src, specifier.slice(2)) : undefined;
  }
  return undefined;
}

function privateOwners(target) {
  const parts = target.split(sep);
  const owners = [];
  for (let i = 1; i < parts.length; i += 1) {
    if (parts[i] === 'components' && parts[i - 1] !== 'src') {
      owners.push(parts.slice(0, i).join(sep));
    }
  }
  return owners;
}

export default {
  meta: {
    type: 'problem',
    docs: {
      description: 'A nested components/ folder is private to their owner',
    },
    schema: [],
    messages: {
      private:
        "'{{specifier}}' reaches into a private components folder of another component: move the component up to the nearest folder both users share (.agents/rules/components.md).",
    },
  },
  create(context) {
    const file = resolve(context.filename);

    function check(source) {
      if (source?.type !== 'Literal' || typeof source.value !== 'string')
        return;
      const target = resolveSpecifier(file, source.value);
      if (!target) return;
      const outside = privateOwners(target).some(
        (owner) => !file.startsWith(owner + sep),
      );
      if (outside) {
        context.report({
          node: source,
          messageId: 'private',
          data: { specifier: source.value },
        });
      }
    }

    return {
      ImportDeclaration: (node) => check(node.source),
      ExportNamedDeclaration: (node) => check(node.source),
      ExportAllDeclaration: (node) => check(node.source),
      ImportExpression: (node) => check(node.source),
    };
  },
};
