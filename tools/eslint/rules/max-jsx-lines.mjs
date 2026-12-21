// local/max-jsx-lines: a component file holds at most `max` lines of JSX (700 in
// eslint.config.mjs; .agents/rules/code-style.md, "File length").
//
// Adds up the lines spanned by the file's outermost JSX elements and fragments, the ones that
// sit inside no other JSX, and reports tooLong on the file when the sum passes `max`.

export default {
  meta: {
    type: 'suggestion',
    docs: { description: 'A file holds at most `max` lines of JSX' },
    schema: [
      {
        type: 'object',
        properties: { max: { type: 'integer', minimum: 0 } },
        additionalProperties: false,
      },
    ],
    messages: {
      tooLong:
        'This file holds {{count}} lines of JSX, more than {{max}}: split the component (.agents/rules/code-style.md).',
    },
  },
  create(context) {
    const max = context.options[0]?.max ?? 700;
    let depth = 0;
    let count = 0;

    function enter(node) {
      if (depth === 0) count += node.loc.end.line - node.loc.start.line + 1;
      depth += 1;
    }
    function exit() {
      depth -= 1;
    }

    return {
      JSXElement: enter,
      JSXFragment: enter,
      'JSXElement:exit': exit,
      'JSXFragment:exit': exit,
      'Program:exit'(program) {
        if (count > max) {
          context.report({
            node: program,
            messageId: 'tooLong',
            data: { count, max },
          });
        }
      },
    };
  },
};
