// local/props-interface: a declared function's object argument is typed by a named interface,
// and props interfaces carry the names .agents/rules/code-style.md and components.md give them.
//
// Checks declared functions only: a function declaration, or an arrow or function expression
// assigned to a name. Inline callbacks are never reported. It reports:
// - inlineProps: a parameter typed by an inline object type instead of an interface;
// - exportedIProps: an exported interface named IProps (an exported one carries its full name);
// - propsName: outside a types.ts, an exported I<Name>Props whose Name is no function the file
//   declares (IPublicUrlProps needs publicUrl, ICardProps needs Card);
// - componentProps: in a .tsx file, a component (a declared function whose name starts with a
//   capital) whose parameter is not typed IProps or I<ComponentName>Props. A component that
//   takes no props has no parameter and is not reported.

import { basename } from 'node:path';

const capitalize = (name) => name.charAt(0).toUpperCase() + name.slice(1);

function declaredName(node) {
  if (node.type === 'FunctionDeclaration') return node.id?.name;
  const parent = node.parent;
  if (
    parent?.type === 'VariableDeclarator' &&
    parent.init === node &&
    parent.id.type === 'Identifier'
  ) {
    return parent.id.name;
  }
  return undefined;
}

function isDeclared(node) {
  if (node.type === 'FunctionDeclaration') return true;
  return (
    node.parent?.type === 'VariableDeclarator' && node.parent.init === node
  );
}

function paramType(param) {
  const target = param.type === 'AssignmentPattern' ? param.left : param;
  return target.typeAnnotation?.typeAnnotation;
}

export default {
  meta: {
    type: 'suggestion',
    docs: {
      description:
        'Props and object arguments are typed by an interface named IProps or I<Name>Props',
    },
    schema: [],
    messages: {
      inlineProps:
        'Type this argument with an interface named IProps (or I<FunctionName>Props), not an inline object type (.agents/rules/code-style.md).',
      exportedIProps:
        'An exported props interface carries its full name: I<FunctionName>Props, never IProps (.agents/rules/code-style.md).',
      propsName:
        'An exported {{name}} must name a function this file declares, or live in the types.ts beside its component (.agents/rules/components.md).',
      componentProps:
        'The props of {{component}} are typed by IProps or I{{component}}Props (.agents/rules/components.md).',
    },
  },
  create(context) {
    const filename = context.filename;
    const isTsx = filename.endsWith('.tsx');
    const isTypesFile = basename(filename) === 'types.ts';
    const declared = new Set();
    const exportedProps = [];

    function checkFunction(node) {
      if (!isDeclared(node)) return;
      const name = declaredName(node);
      if (name) declared.add(capitalize(name));

      let inline = false;
      for (const param of node.params) {
        if (paramType(param)?.type === 'TSTypeLiteral') {
          inline = true;
          context.report({ node: param, messageId: 'inlineProps' });
        }
      }
      if (inline || !isTsx || !name || !/^[A-Z]/.test(name)) return;
      const first = node.params[0];
      if (!first) return;
      const type = paramType(first);
      const typeName =
        type?.type === 'TSTypeReference' && type.typeName.type === 'Identifier'
          ? type.typeName.name
          : undefined;
      if (typeName !== 'IProps' && typeName !== `I${name}Props`) {
        context.report({
          node: first,
          messageId: 'componentProps',
          data: { component: name },
        });
      }
    }

    return {
      FunctionDeclaration: checkFunction,
      FunctionExpression: checkFunction,
      ArrowFunctionExpression: checkFunction,
      'ExportNamedDeclaration > TSInterfaceDeclaration'(node) {
        const name = node.id.name;
        if (name === 'IProps') {
          context.report({
            node: node.id,
            messageId: 'exportedIProps',
          });
          return;
        }
        if (!isTypesFile && /^I.+Props$/.test(name))
          exportedProps.push(node.id);
      },
      'Program:exit'() {
        for (const id of exportedProps) {
          const target = id.name.slice(1, -'Props'.length);
          if (!declared.has(target)) {
            context.report({
              node: id,
              messageId: 'propsName',
              data: { name: id.name },
            });
          }
        }
      },
    };
  },
};
