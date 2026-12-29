这里列出了 Lox 的完整文法。书中介绍各项语言特性时，已经分别给出了相应的文法规则。现在把它们汇集到一处，方便查阅。

## 句法规则 <!-- #syntax-grammar -->

语法分析器依据这些规则，把一维的词法单元序列组织成层层嵌套的语法树。分析从第一条规则开始，它能匹配整个 Lox 程序，或是在交互式解释器（REPL）中输入的一段代码。

```ebnf
program        → declaration* EOF ;
```

### 声明 <!-- #declarations -->

程序由一系列声明组成。这里的“声明”既包括引入新标识符绑定的语句，也涵盖其他各类语句。

```ebnf
declaration    → classDecl
               | funDecl
               | varDecl
               | statement ;

classDecl      → "class" IDENTIFIER ( "<" IDENTIFIER )?
                 "{" function* "}" ;
funDecl        → "fun" function ;
varDecl        → "var" IDENTIFIER ( "=" expression )? ";" ;
```

### 语句 <!-- #statements -->

其余这些语句会产生副作用，但本身不引入新的绑定。

```ebnf
statement      → exprStmt
               | forStmt
               | ifStmt
               | printStmt
               | returnStmt
               | whileStmt
               | block ;

exprStmt       → expression ";" ;
forStmt        → "for" "(" ( varDecl | exprStmt | ";" )
                           expression? ";"
                           expression? ")" statement ;
ifStmt         → "if" "(" expression ")" statement
                 ( "else" statement )? ;
printStmt      → "print" expression ";" ;
returnStmt     → "return" expression? ";" ;
whileStmt      → "while" "(" expression ")" statement ;
block          → "{" declaration* "}" ;
```

注意，`block` 虽然是条语句规则，也会作为非终结符出现在其他规则中，例如用来表示函数体。

### 表达式 <!-- #expressions -->

表达式会产生值。Lox 提供了多种优先级不同的一元和二元运算符。有些语言的文法把优先级关系留到别处规定。这里我们给每一级优先级单列一条规则，把这种关系直接写进文法。

```ebnf
expression     → assignment ;

assignment     → ( call "." )? IDENTIFIER "=" assignment
               | logic_or ;

logic_or       → logic_and ( "or" logic_and )* ;
logic_and      → equality ( "and" equality )* ;
equality       → comparison ( ( "!=" | "==" ) comparison )* ;
comparison     → term ( ( ">" | ">=" | "<" | "<=" ) term )* ;
term           → factor ( ( "-" | "+" ) factor )* ;
factor         → unary ( ( "/" | "*" ) unary )* ;

unary          → ( "!" | "-" ) unary | call ;
call           → primary ( "(" arguments? ")" | "." IDENTIFIER )* ;
primary        → "true" | "false" | "nil" | "this"
               | NUMBER | STRING | IDENTIFIER | "(" expression ")"
               | "super" "." IDENTIFIER ;
```

### 辅助规则 <!-- #utility-rules -->

为了让上面的规则更简洁，我们把几处反复用到的部分提取出来，写成了下面几条辅助规则。

```ebnf
function       → IDENTIFIER "(" parameters? ")" block ;
parameters     → IDENTIFIER ( "," IDENTIFIER )* ;
arguments      → expression ( "," expression )* ;
```

## 词法规则 <!-- #lexical-grammar -->

扫描器依据词法规则把字符组合成词法单元。Lox 的句法用[上下文无关文法][context free]描述，词法则用[正则文法][regular]描述。注意，下面没有一条递归规则。字符串规则里，尖括号中的英文表示“双引号以外的任意字符”，换行符也包括在内。

[context free]: https://en.wikipedia.org/wiki/Context-free_grammar
[regular]: https://en.wikipedia.org/wiki/Regular_grammar

```ebnf
NUMBER         → DIGIT+ ( "." DIGIT+ )? ;
STRING         → "\"" <any char except "\"">* "\"" ;
IDENTIFIER     → ALPHA ( ALPHA | DIGIT )* ;
ALPHA          → "a" ... "z" | "A" ... "Z" | "_" ;
DIGIT          → "0" ... "9" ;
```
