// The project's own ESLint plugin, loaded by eslint.config.mjs as `local`. Its rules enforce
// .agents/rules/code-style.md and .agents/rules/components.md; each rule file says what it checks.

import componentFolder from './rules/component-folder.mjs';
import maxJsxLines from './rules/max-jsx-lines.mjs';
import oneFunctionPerFile from './rules/one-function-per-file.mjs';
import privateComponents from './rules/private-components.mjs';
import propsInterface from './rules/props-interface.mjs';
import viewNoStatefulHooks from './rules/view-no-stateful-hooks.mjs';

export default {
  meta: { name: 'local' },
  rules: {
    'component-folder': componentFolder,
    'max-jsx-lines': maxJsxLines,
    'one-function-per-file': oneFunctionPerFile,
    'private-components': privateComponents,
    'props-interface': propsInterface,
    'view-no-stateful-hooks': viewNoStatefulHooks,
  },
};
