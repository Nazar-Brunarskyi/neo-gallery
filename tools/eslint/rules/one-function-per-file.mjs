// local/one-function-per-file: a helper or hook file holds exactly one function
// (.agents/rules/code-style.md, "One function per folder").
//
// Counts the functions declared at the top level of the file: function declarations, and arrow
// or function expressions assigned to a name, exported or not. Callbacks written inline, and
// functions declared inside the one function, do not count. Every function after the first is
// reported as tooMany. eslint.config.mjs applies it to utils/ folders and hooks.

function topLevelFunctions(program) {
  const found = [];
  for (const statement of program.body) {
    const node =
      statement.type === 'ExportNamedDeclaration' ||
      statement.type === 'ExportDefaultDeclaration'
        ? statement.declaration
        : statement;
    if (!node) continue;
    if (node.type === 'FunctionDeclaration') {
      found.push(node);
    } else if (node.type === 'VariableDeclaration') {
      for (const declarator of node.declarations) {
        const init = declarator.init;
        if (
          init?.type === 'ArrowFunctionExpression' ||
          init?.type === 'FunctionExpression'
        ) {
          found.push(declarator);
        }
      }
    }
  }
  return found;
}

export default {
  meta: {
    type: 'suggestion',
    docs: {
      description: 'A helper or hook file holds exactly one function',
    },
    schema: [],
    messages: {
      tooMany:
        'A helper or hook file holds one function: move this one to a file of its own, named after it (.agents/rules/code-style.md).',
    },
  },
  create(context) {
    return {
      Program(program) {
        for (const node of topLevelFunctions(program).slice(1)) {
          context.report({ node, messageId: 'tooMany' });
        }
      },
    };
  },
};
