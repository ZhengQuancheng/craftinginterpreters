// Only translate explanatory comments when displaying a snippet. The original
// sources, chapter builds, literal output and [aside] markers stay unchanged.
const _comments = {
  'For now, just print the tokens.': '暂时只打印词法单元。',
  'Indicate an error in the exit code.': '用退出码表明出错了。',
  'Single-character tokens.': '单字符词法单元。',
  'One or two character tokens.': '由一个或两个字符组成的词法单元。',
  'Literals.': '字面量。',
  'Keywords.': '关键字。',
  'We are at the beginning of the next lexeme.': '现在位于下一个词素的开头。',
  'A comment goes until the end of the line.': '注释一直延伸到行尾。',
  'Ignore whitespace.': '忽略空白字符。',
  'The closing ".': '结尾的双引号。',
  'Trim the surrounding quotes.': '去掉两端的引号。',
  'Look for a fractional part.': '看看有没有小数部分。',
  'Consume the "."': '读掉小数点。',
  'The AST classes.': '生成抽象语法树的节点类。',
  'Constructor.': '构造方法。',
  'Store parameters in fields.': '把传入的参数保存在字段中。',
  'Fields.': '字段。',
  'The base accept() method.': '基类的 accept() 方法。',
  'Visitor pattern.': '访问者模式。',
  'Stop if there was a syntax error.': '出现语法错误就停止执行。',
  'Unreachable.': '不会执行到这里。',
  'More here...': '这里还有其他代码……',
  'Stop if there was a resolution error.': '名称解析出错就停止执行。',
  'The closing quote.': '结尾的引号。',
  'Consume the ".".': '读掉小数点。',
  'Nothing.': '什么也不做。',
  'What goes here?': '这里该写什么？',
  'Compile the operand.': '编译操作数。',
  'Emit the operator instruction.': '生成运算符对应的指令。',
  'Find the entry.': '找到条目。',
  'Place a tombstone in the entry.': '在这个条目里放一块墓碑。',
  'Empty entry.': '空条目。',
  'We found a tombstone.': '找到了墓碑。',
  'We found the key.': '找到了要查的键。',
  'Stop if we find an empty non-tombstone entry.': '遇到空条目且没有墓碑，就停止查找。',
  'We found it.': '找到了要查的字符串。',
  'Exit interpreter.': '退出解释器。',
  'Do nothing.': '什么也不做。',
  '-2 to adjust for the bytecode for the jump offset itself.':
      '减去 2，扣除跳转偏移量本身占用的两个字节。',
  'No initializer.': '没有初始化子句。',
  'Jump out of the loop if the condition is false.': '条件为假就跳出循环。',
  'Condition.': '弹出条件值。',
  'Non-callable object type.': '这类对象不可调用。',
  'Instance.': '弹出实例。',
  'Subclass.': '弹出子类。',
  'Nested Expr classes here...': '这里嵌套定义 Expr 的各个子类……',
  'Nested Stmt classes here...': '这里嵌套定义 Stmt 的各个子类……',
};

String localizeComment(String line) {
  var index = line.indexOf('// ');
  if (index == -1) return line;
  var text = _comments[line.substring(index + 3)];
  if (text == null) return line;
  return line.substring(0, index + 3) + text;
}
