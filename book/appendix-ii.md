为了给 jlox 自动生成语法树节点类，我们曾经写过[一个小脚本][generator]。下面列出它生成的代码，供你参考。

[generator]: representing-code.html#metaprogramming-the-trees

## 表达式 <!-- #expressions -->

我们最先接触到的语法树节点是表达式，详见“[代码的表示](representing-code.html)”一章。基类 Expr 定义了访问者接口，用于根据表达式的具体类型分派操作。各个表达式子类都嵌套在这个类中。

^code expr

### 赋值表达式 <!-- #assign-expression -->

变量赋值见“[语句与状态](statements-and-state.html#assignment)”一章。

^code expr-assign

### 二元表达式 <!-- #binary-expression -->

二元运算符见“[代码的表示](representing-code.html)”一章。

^code expr-binary

### 调用表达式 <!-- #call-expression -->

函数调用表达式见“[函数](functions.html#function-calls)”一章。

^code expr-call

### 属性读取表达式 <!-- #get-expression -->

访问属性的表达式（即 get 表达式）见“[类](classes.html#properties-on-instances)”一章。

^code expr-get

### 分组表达式 <!-- #grouping-expression -->

如何用圆括号给表达式分组，见“[代码的表示](representing-code.html)”一章。

^code expr-grouping

### 字面量表达式 <!-- #literal-expression -->

字面量表达式见“[代码的表示](representing-code.html)”一章。

^code expr-literal

### 逻辑表达式 <!-- #logical-expression -->

逻辑运算符 `and` 和 `or` 见“[控制流](control-flow.html#logical-operators)”一章。

^code expr-logical

### 属性赋值表达式 <!-- #set-expression -->

给属性赋值的表达式（即 set 表达式）见“[类](classes.html#properties-on-instances)”一章。

^code expr-set

### super 表达式 <!-- #super-expression -->

`super` 表达式见“[继承](inheritance.html#calling-superclass-methods)”一章。

^code expr-super

### this 表达式 <!-- #this-expression -->

`this` 表达式见“[类](classes.html#this)”一章。

^code expr-this

### 一元表达式 <!-- #unary-expression -->

一元运算符见“[代码的表示](representing-code.html)”一章。

^code expr-unary

### 变量表达式 <!-- #variable-expression -->

读取变量的表达式见“[语句与状态](statements-and-state.html#variable-syntax)”一章。

^code expr-variable

## 语句 <!-- #statements -->

语句构成了另一套语法树节点类层次结构，独立于表达式。我们在“[语句与状态](statements-and-state.html)”一章中引入了最初的几种语句。

^code stmt

### 块语句 <!-- #block-statement -->

用花括号围起来、定义局部作用域的块语句，见“[语句与状态](statements-and-state.html#block-syntax-and-semantics)”一章。

^code stmt-block

### 类声明语句 <!-- #class-statement -->

不用说，类声明当然在“[类](classes.html#class-declarations)”一章里。

^code stmt-class

### 表达式语句 <!-- #expression-statement -->

表达式语句见“[语句与状态](statements-and-state.html#statements)”一章。

^code stmt-expression

### 函数声明语句 <!-- #function-statement -->

你猜对了，函数声明就在“[函数](functions.html#function-declarations)”一章里。

^code stmt-function

### if 语句 <!-- #if-statement -->

`if` 语句见“[控制流](control-flow.html#conditional-execution)”一章。

^code stmt-if

### print 语句 <!-- #print-statement -->

`print` 语句见“[语句与状态](statements-and-state.html#statements)”一章。

^code stmt-print

### return 语句 <!-- #return-statement -->

有了函数才谈得上从函数中返回，所以 `return` 语句是在“[函数](functions.html#return-statements)”一章里介绍的。

^code stmt-return

### 变量声明语句 <!-- #variable-statement -->

变量声明见“[语句与状态](statements-and-state.html#variable-syntax)”一章。

^code stmt-var

### while 语句 <!-- #while-statement -->

`while` 语句见“[控制流](control-flow.html#while-loops)”一章。

^code stmt-while
