> 若未曾透彻了解一件事物的本性，便无从谈起对它的爱与恨。对所爱之物了解得越深，爱也越深。所知甚少，便只能爱得浅薄，甚至无从去爱。
>
> <cite>列奥纳多·达·芬奇</cite>

走过十一章，你电脑上的解释器已经实现了一门近乎完整的脚本语言。要是能再内置几种数据结构，比如列表和映射，当然更好。文件读写、用户输入之类的功能，也确实需要有个核心库来提供。不过，语言本身已经够用了。我们有了一门小巧的过程式语言，跟 BASIC、Tcl、去掉宏的 Scheme，以及早期版本的 Python 和 Lua 一脉相承。

要是搁在 20 世纪 80 年代，我们大概就此收工了。可如今，许多流行语言都支持“面向对象编程”。给 Lox 也加上这个功能，用户在编写大型程序时，就有了一套用着顺手的工具。即便你个人并不<span name="hate">喜欢</span>面向对象编程（OOP），这一章和[下一章][inheritance]也能帮你弄懂，别人是怎样设计和构建对象系统的。

[inheritance]: inheritance.html

<aside name="hate">

不过，如果你*实在*讨厌类，也可以跳过这两章。它们跟书中其他部分相对独立。就我个人而言，多了解一下自己不喜欢的东西，往往很有好处。远远看去，事情似乎都很简单，可走近了，看清了细节，我的看法往往也不再那么非黑即白了。

</aside>

## 面向对象编程与类 <!-- #oop-and-classes -->

面向对象编程大致有三条路可走，分别是类、[原型][prototypes]和<span name="multimethods">[多重方法][multimethods]</span>。类出现得最早，也最流行。随着 JavaScript 的兴起（[Lua][lua] 也出了一份力），原型也比过去更广为人知。[稍后][later]我会多聊聊原型。至于 Lox，咱们就走那条最“经典”的路，用类（class）。

[prototypes]: http://gameprogrammingpatterns.com/prototype.html
[multimethods]: https://en.wikipedia.org/wiki/Multiple_dispatch
[lua]: https://www.lua.org/pil/13.4.1.html
[later]: #design-note

<aside name="multimethods">

三者之中，你最陌生的恐怕是多重方法。它让系统根据多个实参的类型来决定调用哪个方法。我很想多聊聊它们。以前我出于兴趣，专门围绕多重方法设计过[一门语言][magpie]，那感觉简直*棒极了*。可惜一本书能装下的内容终归有限。如果想进一步了解，可以看看 [CLOS][clos]（Common Lisp 的对象系统）、[Dylan][dylan]、[Julia][julia] 或 [Raku][raku]。

[clos]: https://en.wikipedia.org/wiki/Common_Lisp_Object_System
[magpie]: http://magpie-lang.org/
[dylan]: https://opendylan.org/
[julia]: https://julialang.org/
[raku]: https://docs.raku.org/language/functions#Multi-dispatch

</aside>

你已经跟我一起写了上千行 Java 代码，我就当你不需要我详细介绍什么是面向对象了。它的主要目标，是把数据和操作这些数据的代码打包放在一起。为此，用户要声明一个*类*，由它完成下面几件事。

<span name="circle"></span>

1. 对外提供*构造器*，用来创建并初始化这个类的新*实例*。

2. 提供存储和访问实例*字段*的途径。

3. 定义一组由这个类的所有实例共享的*方法*，对各个实例自身的状态进行操作。

这差不多是能精简到的极限了。从 Simula 开始，大多数面向对象语言都支持通过继承在类之间复用行为。我们到[下一章][inheritance]再加继承。即使暂且搁下这一项，眼前的工作也不少。这一章很长，等上面几样东西差不多都备齐了，才能看清它们是怎么配合的。攒足精神，咱们开工。

<aside name="circle">

<img src="image/classes/circle.png" alt="类定义方法，也提供构造器。构造器创建实例，实例存放字段，方法访问字段。" />

好一幅《生生不息》（Circle of Life），就差埃尔顿·约翰爵士来献唱了。

</aside>

[inheritance]: inheritance.html

## 类声明 <!-- #class-declarations -->

老规矩，从语法开始。`class` 语句会引入一个新名字，所以它归入文法中的 `declaration` 规则。

```ebnf
declaration    → classDecl
               | funDecl
               | varDecl
               | statement ;

classDecl      → "class" IDENTIFIER "{" function* "}" ;
```

新的 `classDecl` 规则用到了我们[先前][function rule]定义的 `function` 规则。再看一眼，温习一下。

[function rule]: functions.html#function-declarations

```ebnf
function       → IDENTIFIER "(" parameters? ")" block ;
parameters     → IDENTIFIER ( "," IDENTIFIER )* ;
```

用大白话说，类声明以关键字 `class` 开头，接下来是类名，最后是用花括号括起来的类体。类体里是一系列方法声明。方法声明与函数声明的区别在于，方法前面不用写关键字 <span name="fun">`fun`</span>。每个方法都由名字、形参列表和方法体组成。举个例子。

<aside name="fun">

方法前面没写 fun（乐趣），可不代表方法就没意思。

</aside>

```lox
class Breakfast {
  cook() {
    print "Eggs a-fryin'!";
  }

  serve(who) {
    print "Enjoy your breakfast, " + who + ".";
  }
}
```

跟大多数动态类型语言一样，Lox 不在类声明里显式列出字段。实例就像一个随手装东西的袋子，你觉得需要什么字段，写几行普通的命令式代码就能添上。

回到 AST 生成器，给文法规则 `classDecl` 加一个专门的语句<span name="class-ast">节点</span>。

^code class-ast (1 before, 1 after)

<aside name="class-ast">

新节点的生成代码见[附录二][appendix-class]。

[appendix-class]: appendix-ii.html#class-statement

</aside>

这个节点存放类名和类体里的方法。表示方法时，我们直接用现成的 Stmt.Function 类，原先函数声明的 AST 节点用的就是它。方法所需的名字、形参列表和方法体，它全都有。

凡是允许声明名字的地方，都可以声明类。识别类声明靠的是开头的关键字 `class`。

^code match-class (1 before, 1 after)

接着，调用这个方法。

^code parse-class-declaration

跟大多数语法分析方法相比，这一个内容多些，不过大体上还是照着文法来的。既然关键字 `class` 已经读掉了，接下来就找类名，然后是左花括号。一进入类体，就不断分析方法声明，直到遇到右花括号。每条方法声明都交给 `function()` 分析。我们在[介绍函数的那一章][functions]定义过这个方法。

[functions]: functions.html

跟语法分析器里其他次数不定的循环一样，这里也要检查是否到了文件末尾。正确的代码不会遇到这种情况，因为类声明末尾应该有个右花括号。可万一用户写错语法，忘了给类体收尾，这一检查就能保证语法分析器不会陷入死循环。

最后，把类名和方法列表装进一个 Stmt.Class 节点，语法分析就完成了。搁在以前，下一步就该直奔解释器了。现在，我们得先让这个节点在名称解析器里走一趟。

^code resolver-visit-class

暂时先不管怎么解析方法本身，眼下只要声明并定义类名就好。把类声明成局部变量并不常见，但既然 Lox 允许，我们就得正确处理。

现在来解释执行类声明。

^code interpreter-visit-class

这跟执行函数声明很相似。先在当前环境里声明类名，再把类的*语法节点*转换成 LoxClass 对象，也就是类在*运行时*的表示。然后回过头来，把这个类对象存进刚刚声明的变量。把变量绑定分成这两步，类就可以在自己的方法里引用自己了。

在这一章余下的篇幅里，我们还会不断完善 LoxClass。第一版先写成这样。

^code lox-class

还真就是把名字包了一层。连方法都还没存呢。用处暂时不大，好在它有个 `toString()` 方法，我们可以写一小段脚本，验证类声明确实经过了语法分析和解释执行。

```lox
class DevonshireCream {
  serveOn() {
    return "Scones";
  }
}

print DevonshireCream; // 打印 "DevonshireCream"。
```

## 创建实例 <!-- #creating-instances -->

类有了，可它还干不了什么。Lox 没有可以直接通过类本身调用的“静态”方法，所以没有实实在在的实例，类就派不上用场。下一步自然是创建实例。

面向对象语言在不少语法和语义上已经颇有共识，创建实例的方式却五花八门。Ruby 沿袭 Smalltalk 的做法，在类对象本身上调用一个方法来创建实例，透着一种<span name="turtles">递归</span>的优雅。C++ 和 Java 等语言专门设了个 `new` 关键字来让新对象降生。Python 则要你像调用函数一样“调用”类本身。（一向特立独行的 JavaScript，两种做法多少都沾一点儿。）

<aside name="turtles">

在 Smalltalk 里，连*类*都是通过在已有对象上调用方法来创建的。那个对象通常就是新类想要的超类。颇有点儿“大乌龟底下还驮着一只大乌龟”的味道。一直追到最底下，才碰到 Object 和 Metaclass 等几个神奇的类。它们是运行时系统*凭空*变出来的。

</aside>

我给 Lox 挑了个最省事的办法。类对象和函数调用都已经有了，那就把调用表达式用在类对象上，以此创建新实例。这样一来，类就像个工厂函数，专门生产自己的实例。我觉得这很优雅，还省得引入 `new` 之类的新语法。所以，我们可以跳过前端，直接去改运行时的代码。

目前，如果你试着这样写……

```lox
class Bagel {}
Bagel();
```

得到的会是一个运行时错误。`visitCallExpr()` 会检查被调用的对象是否实现了 `LoxCallable` 接口。LoxClass 没有实现，所以会报错。我是说，*暂时*还没实现。

^code lox-class-callable (2 before, 1 after)

实现这个接口需要两个方法。

^code lox-class-call-arity

有意思的是 `call()`。“调用”一个类时，它会为这个类创建一个新的 LoxInstance 对象并返回。解释器通过 `arity()` 方法来检查传给可调用对象的实参数量是否正确。暂时先规定一个实参也不能传。等讲到用户自定义的构造器，我们再回头改。

这就轮到 LoxInstance 上场了。它是 Lox 类的实例在运行时的表示。照旧，第一版先从小处着手。

^code lox-instance

跟 LoxClass 一样，它现在也就搭了个架子，不过我们才刚刚起步。想试试的话，可以跑一下这段脚本。

```lox
class Bagel {}
var bagel = Bagel();
print bagel; // 打印 "Bagel instance"。
```

这段程序做的事不多，好歹已经能做*点儿什么*了。

## 实例的属性 <!-- #properties-on-instances -->

有了实例，就该让它派上用场了。现在面前有个岔路口。可以先加行为，也就是方法。也可以从状态入手，先加属性。我们走后一条路。你很快就会看到，这两样东西会以一种有趣的方式交织在一起，先把属性做出来，理解起来会容易些。

处理状态时，Lox 沿用 JavaScript 和 Python 的做法。每个实例都是一组可随时扩充的、带名字的值。实例所属类的方法能访问和修改属性，类<span name="outside">外面</span>的代码也可以。访问属性用的是 `.` 语法。

<aside name="outside">

允许类外的代码直接修改对象的字段，违背了面向对象编程的一项信条，即类应当*封装*状态。有些语言在这个问题上更讲原则。Smalltalk 用普通的标识符访问字段。说白了，字段就是些仅在类的方法里可见的变量。Ruby 用 `@` 后跟名字的方式访问对象的字段。这种写法在方法里访问的总是当前对象的状态。

不管你觉得是好是坏，Lox 对面向对象这套信条，倒没那么虔诚。

</aside>

```lox
someObject.someProperty
```

在表达式后面接上 `.` 和一个标识符，就可以读取对象的属性。点号前的表达式算出要访问的对象，点号后的标识符给出属性名。这个点号跟函数调用表达式里的圆括号优先级相同。要把它放进文法，只需把原先的 `call` 规则换成下面这样。

```ebnf
call           → primary ( "(" arguments? ")" | "." IDENTIFIER )* ;
```

在一个基本表达式之后，括号表示的调用和点号表示的属性访问可以任意混搭，连成一串。“属性访问表达式”叫起来有点儿长，从这里起，我们就叫它“取值表达式”（get expression）。

### 取值表达式 <!-- #get-expressions -->

相应的<span name="get-ast">语法树节点</span>如下。

^code get-ast (1 before, 1 after)

<aside name="get-ast">

新节点的生成代码见[附录二][appendix-get]。

[appendix-get]: appendix-ii.html#get-expression

</aside>

照着文法，新增的语法分析代码放进现有的 `call()` 方法。

^code parse-property (3 before, 4 after)

外层的 `while` 循环对应文法规则中的 `*`。我们顺着词法单元往前读，碰到圆括号就构造调用表达式，碰到点号就构造取值表达式，一路串起来，像这样。

<img src="image/classes/zip.png" alt="循环逐次读入点号和左圆括号，把 egg.scramble(3).with(cheddar) 分析为交替嵌套的属性访问与调用节点。" />

新建的 Expr.Get 节点会交给名称解析器。

^code resolver-visit-get

好吧，这里没多少事可做。属性是<span name="dispatch">动态</span>查找的，所以无须静态解析。名称解析时，只递归处理点号左边的表达式。真正访问属性的工作发生在解释器里。

<aside name="dispatch">

从代码就能直接看出，Lox 里的属性分派是动态的。做静态解析时，我们根本不处理属性名。

</aside>

^code interpreter-visit-get

首先，对点号左边的表达式求值，得到要访问的对象。在 Lox 中，只有类的实例才有属性。如果对象是别的类型，比如一个数，试图从它身上取属性就会引发运行时错误。

如果对象是 LoxInstance，就请它查找属性。看来，是时候让 LoxInstance 保存一些实实在在的状态了。一张映射表就够用。

^code lox-instance-fields (1 before, 2 after)

映射表中的每个键都是属性名，对应的值就是属性值。要在实例上查找属性，代码如下。

^code lox-instance-get-property

<aside name="hidden">

每次访问字段都查一遍哈希表，对于许多语言实现来说已经够快，却还不够理想。JavaScript 等语言的高性能虚拟机会用上“[隐藏类][hidden classes]”之类的精巧优化手段，来避开这笔开销。

有意思的是，许多为了让动态语言跑得更快而发明的优化，都基于同一个观察。即使是在动态语言里，大多数代码所处理的对象，其类型和字段也相当固定。

[hidden classes]: http://richardartoul.github.io/jekyll/update/2015/04/26/hidden-classes.html

</aside>

有个值得琢磨的边界情况。要是实例上根本*没有*这个名字的属性，该怎么办？我们可以悄悄返回 `nil` 之类的占位值。不过，凭我使用 JavaScript 等语言的经验，这种做法掩盖 bug 的时候多，真正派上用场的时候少。所以，我们决定把它当成运行时错误。

于是，我们首先检查实例到底有没有这个名字的字段。只有确实存在，才返回字段的值。否则就报错。

注意到没有，刚才我说的还是“属性”，现在却改口说“字段”了。这两者有一点微妙的差别。字段是直接保存在实例里、带有名字的一份状态。属性嘛，则是取值表达式可能返回的、有名字的某样*东西*。每个字段都是属性，但我们<span name="foreshadowing">稍后</span>就会看到，并非每个属性都是字段。

<aside name="foreshadowing">

哟，埋了个伏笔。这下是不是有点悬念了？

</aside>

按理说，现在已经可以读取对象的属性了。可我们还没法往实例里放进任何状态，自然没有字段可读。想试试看能不能读，得先让它能写。

### 设值表达式 <!-- #set-expressions -->

设值用的语法跟取值一样，区别只在于它出现在赋值号左边。

```lox
someObject.someProperty = value;
```

落实到文法上，我们扩展赋值规则，允许等号左边出现用点号连接的标识符。

```ebnf
assignment     → ( call "." )? IDENTIFIER "=" assignment
               | logic_or ;
```

在赋值号的左边，取值操作可以一个接一个串起来，设值操作却只有最后那一次。不过，规则里引用了 `call`，所以最后一个点号之前可以是任何优先级够高的表达式，包括任意多次*取值*操作。比如下面这样。

<img src="image/classes/setter.png" alt="在 breakfast.omelette.filling.meat = ham 中，逐层取出 omelette 和 filling，最后给 meat 设值。" />

注意，只有*最后*的 `.meat` 是*设值*操作。前面 `.omelette` 和 `.filling` 两段都是*取值*表达式。

变量访问和变量赋值在 AST 中各有一个节点。同样，有了取值节点，还需要配上另一个<span name="set-ast">设值节点</span>。

^code set-ast (1 before, 1 after)

<aside name="set-ast">

新节点的生成代码见[附录二][appendix-set]。

[appendix-set]: appendix-ii.html#set-expression

</aside>

你可能已经忘了，语法分析器处理赋值的办法有点儿特别。读到 `=` 之前，我们很难判断眼前这一串词法单元是不是赋值的左半边。现在，赋值规则的左边又多了 `call`，它能展开成任意长的表达式。要提前看见 `=`，弄清这里是赋值，可能得向前看任意多个词法单元。

我们的诀窍是，先把左边当成普通表达式来分析。等到后面真碰上等号了，再拿已经分析好的表达式，把它转换成赋值所需的语法树节点。

给这个转换过程再加一个分支，负责把等号左边的 Expr.Get 表达式转换成相应的 Expr.Set。

^code assign-set (1 before, 1 after)

语法分析就这样完成了。接着，把节点送进名称解析器。

^code resolver-visit-set

跟 Expr.Get 一样，属性本身是在运行时动态查找的，这里没什么可解析的。只需递归处理 Expr.Set 的两个子表达式，一个给出要设置属性的对象，另一个给出要写入的值。

接下来轮到解释器。

^code interpreter-visit-set

先对表示目标对象的表达式求值，检查结果是不是 LoxInstance。如果不是，就报告运行时错误。如果是，就对等号右侧的表达式求值，把结果存进实例。这需要给 LoxInstance 添一个新方法。

<aside name="order">

这里又有一个容易忽视的语义细节。整个过程分成三个不同的操作。

1. 求出目标对象。

2. 如果它不是类的实例，抛出运行时错误。

3. 求出要写入的值。

用户有可能观察到这几个操作的先后顺序，所以我们得慎重决定，并设法让两套实现保持一致。（译注：两套实现实际上有一处差异。目标不是实例时，jlox 会立即报错，clox 则先对等号右侧求值。如果右侧有副作用，就能看出区别。）

</aside>

^code lox-instance-set-property

这里没什么玄机。我们直接把值塞进存放字段的那张 Java 映射表里。Lox 允许在实例上自由创建新字段，所以不必先看键是否已经存在。

## 类的方法 <!-- #methods-on-classes -->

现在可以创建类的实例，也可以往里放数据了，可类本身还没真*干*什么。实例无非就是一张张映射表，彼此大同小异。要让人感到实例是*属于某个类*的，就得有行为，也就是方法。

热心的语法分析器已经能分析方法声明了，这方面没什么要做的。就连方法*调用*，语法分析器也无须增添任何新功能。我们已经有了 `.`（取值）和 `()`（函数调用）。所谓“方法调用”，把这两样串在一起就是了。

<img src="image/classes/method.png" alt="object.method(argument) 的语法树，先取出方法，再调用它。" />

这就引出了一个有意思的问题。把这两个表达式拆开会怎样？假设下面的 `method` 是 `object` 所属类的一个方法，而非实例上的字段。这段代码应该做什么？

```lox
var m = object.method;
m(argument);
```

这个程序先“查找”方法。甭管查到的是个什么东西，我们先把它存进一个变量，然后再调用它。能这么做吗？你能把方法当作实例上的一个函数来用吗？

那反过来呢？

```lox
class Box {}

fun notMethod(argument) {
  print "called function with " + argument;
}

var box = Box();
box.function = notMethod;
box.function("argument");
```

这个程序创建了一个实例，把一个函数存进实例的字段里，然后用跟调用方法一模一样的语法去调用它。这能行吗？

不同语言给出的答案也不同。真要细说，足够写一篇长文了。对 Lox 来说，两种写法都行。理由有这么几条。先看第二个例子，也就是调用存放在字段里的函数。既然一等函数很有用，把它们存进字段又是再自然不过的事，我们当然想支持这种写法。

第一个例子就没那么显而易见了。支持它的一个理由是，用户通常希望能把子表达式提出来，放进一个局部变量里，而不改变程序的含义。比如，你可以把下面这段代码……

```lox
breakfast(omelette.filledWith(cheese), sausage);
```

改写成这样。

```lox
var eggs = omelette.filledWith(cheese);
breakfast(eggs, sausage);
```

两种写法做的是同一件事。同样，方法调用里的 `.` 和 `()` *本来就是*两个独立的表达式。按理说，我们该能把*查找*方法这一步提出来，把结果存进变量，留到<span name="callback">以后</span>再调用。那就得仔细想想，查找方法时得到的到底是个什么*东西*？碰到下面这样的古怪用法，它又会有什么表现？

<aside name="callback">

回调就是一个很实际的用场。你常常需要传入一个回调，它的全部工作就是调用某个对象上的一个方法。如果能直接取出方法传过去，就省得手写一个函数把它包起来了。比较一下下面这段代码……

```lox
fun callback(a, b, c) {
  object.method(a, b, c);
}

takeCallback(callback);
```

再看这段。

```lox
takeCallback(object.method);
```

</aside>

```lox
class Person {
  sayName() {
    print this.name;
  }
}

var jane = Person();
jane.name = "Jane";

var method = jane.sayName;
method(); // ?
```

如果先从某个实例上拿到一个方法的引用，过一会儿再调用，这个方法还“记得”自己是从哪个实例上取下来的吗？方法里的 `this` 还指向原来那个对象吗？

再来个更刁钻的例子，给脑筋拐个弯儿。

```lox
class Person {
  sayName() {
    print this.name;
  }
}

var jane = Person();
jane.name = "Jane";

var bill = Person();
bill.name = "Bill";

bill.sayName = jane.sayName;
bill.sayName(); // ?
```

最后一行会打印“Bill”吗？毕竟，我们是通过 `bill`*调用*方法的。还是会打印“Jane”，因为一开始我们是从 `jane` 身上取到方法的？

在 Lua 和 JavaScript 中，按各自的惯用写法做同样的事，打印的会是“Bill”。在这个问题上，这两门语言里的“方法”基本都可以看成放在字段里的函数。这样看来，又凭什么说 `sayName` 更该属于 `jane`，而非 `bill` 呢？

Lox 有专门的类语法，我们分得清哪些可调用对象是方法，哪些是普通函数。所以，我们采用 Python、C# 等语言的做法，在取出方法时，就把 `this` “绑定”到当初取出方法的那个实例上。Python 把<span name="bound">这样的对象</span>称为**绑定方法**（bound method）。

<aside name="bound">

嗯，这名字起得多有想象力，对吧？

</aside>

实际编程时，你通常想要的正是这个效果。从某个对象上取出方法的引用，打算以后用作回调，即便碰巧把这个回调存在了另一个对象的字段里，你也希望它还记得原本属于哪个实例。

好，刚才往脑袋里塞了不少语义细节。那些边边角角的情况先放一放，回头再说。眼下先让最基本的方法调用跑起来。类体里的方法声明已经能做语法分析了，下一步就是做名称解析。

^code resolve-methods (1 before, 1 after)

<aside name="local">

眼下，把函数类型存进局部变量确实没什么用。用不了多久，我们就要扩充这段代码，到时候这么写就有道理了。

</aside>

我们遍历类体里的方法，逐个调用当初为处理函数声明写的 `resolveFunction()` 方法。唯一区别在于，这次传入的是 FunctionType 枚举的一个新值。

^code function-type-method (1 before, 1 after)

等到处理 `this` 等跟类有关的特性时，区分方法和普通函数就有用处了。现在先不用操心。好戏在解释器这边。

^code interpret-methods (1 before, 1 after)

解释执行类声明语句时，我们把类的语法表示，也就是 AST 节点，转换成运行时的表示。现在，还得对类里的方法做同样的转换。每条方法声明都摇身一变，成了一个 LoxFunction 对象。

把这些对象收进一张以方法名为键的映射表，再把表存进 LoxClass。

^code lox-class-methods (1 before, 3 after)

实例存状态，类存行为。LoxInstance 有一张字段表，LoxClass 则有一张方法表。方法虽然归类所有，访问时却仍要通过这个类的实例。

^code lox-instance-get-method (5 before, 2 after)

在实例上查找属性时，如果没<span name="shadow">找到</span>对应的字段，就去实例所属的类里查找同名方法。找到了，就返回这个方法。现在，“字段”和“属性”的区别就有实际意义了。访问一个属性，可能得到的是字段，也就是保存在实例上的一份状态，还可能得到实例所属的类里定义的一个方法。

查找方法用的是下面这段代码。

<aside name="shadow">

先查字段，意味着字段会遮蔽同名方法。这个语义细节很微妙，也很重要。

</aside>

^code lox-class-find-method

你大概猜到了，这个方法以后会变得更有意思。眼下，在类的方法表里做一次简单的查找，就足以让我们起步了。试试看。

<span name="crunch"></span>

```lox
class Bacon {
  eat() {
    print "Crunch crunch crunch!";
  }
}

Bacon().eat(); // 打印 "Crunch crunch crunch!"。
```

<aside name="crunch">

要是你喜欢有嚼劲的培根，不爱吃煎得嘎嘣脆的，那就多包涵啦。随时可以按自己的口味调整脚本。

</aside>

## 关键字 this <!-- #this -->

现在，我们既能给对象定义行为，也能给它存放状态，可两者还没连起来。在方法里，我们没法访问“当前”对象的字段，也没法调用它的其他方法。所谓当前对象，就是调用这个方法所针对的那个实例。

要访问这个实例，得先给它起个<span name="i">名字</span>。Smalltalk、Ruby 和 Swift 用的是“self”。Simula、C++、Java 等语言用的是“this”。Python 习惯上也用“self”，不过严格说来，叫什么都行。

<aside name="i">

用“I”（我）应该挺贴切。可把“i”用作循环变量的习惯比面向对象编程还早，一直能追溯到 Fortran。先辈们当年随手一选，苦的是我们这些后人。

</aside>

Lox 的风格总体上向 Java 看齐，所以我们就用“this”。在方法体里，`this` 表达式求值得到的就是调用这个方法所针对的实例。说得更精确些，既然取出方法和调用方法分成两步，它指向的就是当初*取出*方法时所用的对象。

这可给我们添了点儿麻烦。看这里。

```lox
class Egotist {
  speak() {
    print this;
  }
}

var method = Egotist().speak;
method();
```

倒数第二行，我们从该类的一个实例上取到了 `speak()` 方法的引用。取回的是一个函数。这个函数得记住自己是从哪个实例上取下来的，这样，等到*后来*在最后一行调用函数时，才能找到那个实例。

我们得在取出方法的那一刻抓住 `this`，想个办法把它附在函数上，想留多久就能留多久。嗯……让一些额外的数据跟着函数走？听起来是不是特别像*闭包*？

查找方法时会返回一个函数。要是在这个函数的外围环境里，把 `this` 定义成一个隐藏变量，以后在函数体里用到 `this` 时，就能找到它了。LoxFunction 已经有保留外围环境的本事，我们需要的工具这就齐了。

来走一遍下面这个例子，看看它是怎么工作的。

```lox
class Cake {
  taste() {
    var adjective = "delicious";
    print "The " + this.flavor + " cake is " + adjective + "!";
  }
}

var cake = Cake();
cake.flavor = "German chocolate";
cake.taste(); // 打印 "The German chocolate cake is delicious!"。
```

最初执行类定义时，我们为 `taste()` 创建了一个 LoxFunction。它的闭包捕获了包围着类的环境，在这个例子里就是全局环境。于是，存进类的方法表里的 LoxFunction 就是下面这个样子。

<img src="image/classes/closure.png" alt="刚定义 taste() 方法时，它的闭包直接引用全局环境。" />

对取值表达式 `cake.taste` 求值时，我们创建一个新环境，把 `this` 绑定到取出方法的那个对象上（这里是 `cake`）。然后创建一个*新*的 LoxFunction。它跟原来的函数共用同一份代码，但闭包用的是这个新环境。

<img src="image/classes/bound-method.png" alt="取出 cake.taste 时，新环境把 this 绑定到 cake 所指的实例，父环境仍是全局环境。" />

通过属性访问取出方法时，返回的就是这个新的 LoxFunction。等到后来用 `()` 表达式调用这个函数时，我们照常为方法体创建一个环境。

<img src="image/classes/call.png" alt="调用 taste() 又创建一层函数体环境，其中 adjective 的值为 delicious。往外一层找到 this，再往外就是全局环境。" />

方法体环境的父环境，就是先前为了把 `this` 绑定到当前对象上而创建的那个环境。于是，方法体里凡是用到 `this` 的地方，都能顺利找到那个实例。

复用已有的环境代码来实现 `this`，还有个好处。即使方法和函数以一些有趣的方式交织在一起，也能自然地处理。比如这样。

```lox
class Thing {
  getCallback() {
    fun localFunction() {
      print this;
    }

    return localFunction;
  }
}

var callback = Thing().getCallback();
callback();
```

在 JavaScript 等语言里，从方法内部返回一个回调是很常见的做法。这个回调可能需要保留对原对象的访问权，也就是记住方法原先关联的那个 `this` 值。已有的闭包和环境链机制，应该足以正确处理这一切。

动手写吧。第一步，给 `this` 添加<span name="this-ast">新的语法节点</span>。

^code this-ast (1 before, 1 after)

<aside name="this-ast">

新节点的生成代码见[附录二][appendix-this]。

[appendix-this]: appendix-ii.html#this-expression

</aside>

它只有一个词法单元，词法分析器也早已把它识别为保留字，所以语法分析很简单。

^code parse-this (2 before, 2 after)

到了名称解析器这里，你就开始看得出 `this` 有多像个变量了。

^code resolver-visit-this

我们把“this”当作“变量名”，像解析其他局部变量一样解析它。当然，现在这么做还行不通，因为任何作用域里都*没有*声明过“this”。到 `visitClassStmt()` 里把这件事补上。

^code resolver-begin-this-scope (2 before, 1 after)

在进入各个方法体开始解析之前，先压入一个新作用域，把“this”像变量一样定义在里面。等所有方法都解析完，再丢掉这层外围作用域。

^code resolver-end-this-scope (2 before, 1 after)

这样，每当遇到 `this` 表达式（至少在方法里是这样），它都会解析到一个“局部变量”上。这个变量定义在紧挨着方法体所在块外面的一个隐式作用域里。

名称解析器给 `this` 增加了一个新*作用域*，解释器也就得给它创建一个对应的*环境*。别忘了，名称解析器的作用域链和解释器的环境链一定要时刻保持同步。在运行时，我们会在实例上找到方法之后，创建这个环境。原来那行代码直接返回方法的 LoxFunction，现在把它换成下面这样。

^code lox-instance-bind-method (1 before, 3 after)

注意，这里多了一次对 `bind()` 的调用。它是这样写的。

^code bind-instance

没多少代码。我们在方法原有的闭包环境里面，再嵌一个新环境。可以说是闭包里套闭包。调用方法时，这个新环境就会成为方法体环境的父环境。

在这个环境里，我们把“this”声明为变量，绑定到传进来的实例上，也就是取出方法时用的那个实例。*大功告成！* 现在，返回的 LoxFunction 随身带着一个专属的小天地，里面的“this”一直绑定在那个对象上。

剩下的工作就是解释执行 `this` 表达式了。跟名称解析器里的做法一样，把它当成普通变量表达式来解释就行。

^code interpreter-visit-this

用刚才那个蛋糕的例子试试吧。还不到二十行代码，解释器就能处理方法里的 `this` 了。哪怕遇到嵌套的类、方法里的函数、指向方法的引用等种种古怪组合，它也能应付自如。

### 误用 this <!-- #invalid-uses-of-this -->

且慢。在方法*外面*用 `this` 会怎么样？比如这样。

```lox
print this;
```

或者这样。

```lox
fun notAMethod() {
  print this;
}
```

如果不在方法里，就没有实例可供 `this` 指向。我们可以给它一个默认值，比如 `nil`，也可以在运行时报错。但用户显然是犯了个错误。越早发现、越早修好，他们就越开心。

名称解析这一步正适合静态地查出这种错误。它已经能检测出现在函数外部的 `return` 语句了。我们照这个思路来处理 `this`。仿照已有的 FunctionType 枚举，再定义一个 ClassType。

^code class-type (1 before, 1 after)

没错，眼下用个布尔值也行。等讲到继承时，我们还要给它加上第三个值，所以现在就用了枚举。我们还添了一个相应的字段 `currentClass`。遍历语法树时，它告诉我们当前是不是在类声明里面。初始值为 `NONE`，表示不在任何类里。

一开始解析类声明，就改掉这个值。

^code set-current-class (1 before, 1 after)

跟 `currentFunction` 一样，先把字段原来的值存进局部变量。这样，我们就能借 JVM 的调用栈维护一叠 `currentClass` 值。即便一个类嵌在另一个类里面，也不会丢掉先前的值。

方法都解析完后，恢复原值，就相当于“弹栈”了。

^code restore-current-class (2 before, 1 after)

解析 `this` 表达式时，只要看一眼 `currentClass` 字段，就知道这个表达式有没有嵌在方法体里。如果没有，就可以报错。

^code this-outside-of-class (1 before, 1 after)

这应该能帮用户正确使用 `this`，也省得解释器到了运行时还得处理这类误用。

## 构造器与初始化器 <!-- #constructors-and-initializers -->

跟类有关的事，我们差不多都能做了。有意思的是，眼看这一章就要结束了，我们却得把目光转向一个起点。方法和字段让我们能把状态和行为封装在一起，确保对象始终*保持*有效状态。那怎么保证一个崭新的对象*一开始*就处在良好的状态呢？

这就需要构造器。我觉得，构造器是一门语言里最难设计好的部分之一。仔细看看其他语言，各项设计到了对象构造这里，往往也会露出些<span name="cracks">缝隙</span>。也许，诞生的那一刻天生就有点儿乱。

<aside name="cracks">

举两个例子。在 Java 里，final 字段尽管必须初始化，你仍有可能在初始化*之前*就读到它。C++ 当初引入异常这么庞大而复杂的特性，一个主要动机就是让构造器能报告错误。

</aside>

“构造”一个对象，其实包含两个操作。

1.  运行时系统为一个全新的实例<span name="allocate">*分配*</span>所需的内存。在大多数语言里，这项操作处在很底层，用户代码接触不到。

    <aside name="allocate">

    C++ 的“[定位 new][placement new]”（placement new）是少有的例外。它把底层细节摊在程序员面前，让你自己指定在哪块内存里构造对象。

    </aside>

2.  接着，调用一段由用户提供的代码，*初始化*这个尚未成形的对象。

[placement new]: https://en.wikipedia.org/wiki/Placement_syntax

听到“构造器”，我们通常想到的是后一个操作。可在那之前，语言本身往往已经替我们做了些准备。其实，Lox 解释器创建新 LoxInstance 对象时，就已经做完前一半了。

现在来做剩下一半，让用户自定义初始化过程。如何写出这段负责设置新对象的代码，各种语言各有各的讲究。C++、Java 和 C# 用的是跟类同名的构造器。Ruby 和 Python 则分别用名为 `initialize` 和 `__init__` 的特殊方法。Lox 也选个简短好记的名字，就叫 `init()`。

到 LoxClass 实现 LoxCallable 接口的地方，再加几行代码。

^code lox-class-call-initializer (2 before, 1 after)

调用一个类时，创建好 LoxInstance 之后，我们会查找名为“init”的方法。如果找到了，就像普通的方法调用一样，立刻把它绑定到新实例上并调用，实参列表原样传过去。

既然有了实参列表，我们也得调整一下类报告自己元数的方式。

^code lox-initializer-arity (1 before, 1 after)

如果类有初始化器，调用类本身时必须传几个实参，就由这个方法的元数决定。不过，为了使用方便，我们并不*强求*每个类都定义初始化器。没有初始化器的类，元数仍然是零。

大体上就这些。我们在调用 `init()` 方法之前就把它绑定好了，所以能在方法体里访问 `this`。有了它，再加上传给类的实参，新实例想怎么初始化，就怎么初始化。

### 直接调用 init() <!-- #invoking-init-directly -->

照例，一踏进新的语义地盘，总能惊起几只稀奇古怪的小动物。看看这个例子。

```lox
class Foo {
  init() {
    print this;
  }
}

var foo = Foo();
print foo.init();
```

能不能通过直接调用对象的 `init()` 方法，给它“重新初始化”？如果可以，调用会返回什么？有个<span name="compromise">合情合理</span>的答案是 `nil`，因为从方法体来看，返回的似乎就该是它。

我通常不喜欢为了迁就实现而在设计上让步。不过，这里倒有个诱人的理由。要是规定 `init()` 方法永远返回 `this`，哪怕直接调用也一样，clox 里构造器的实现就会容易得多。为了让 jlox 跟它保持一致，我们在 LoxFunction 里给这种特殊情况加一点儿处理。

<aside name="compromise">

也许说“不喜欢”有点儿重。实现上的限制和手头的资源影响到语言设计，本来也合情合理。一天就这么多时间，要是这里省点儿工，那里抄条近路，就能更快地把更多功能交给用户，总算下来，用户兴许更开心，干活也更有效率。难的是想清楚，*哪些*地方可以省事，才不至于让用户和将来的自己都骂你目光短浅。

</aside>

^code return-this (2 before, 1 after)

如果函数是初始化器，就忽略它原本要返回的值，强制返回 `this`。为此，我们需要一个新字段 `isInitializer`。

^code is-initializer-field (2 before, 2 after)

不能只看 LoxFunction 的名字是不是“init”。用户完全可能定义一个叫这个名字的普通*函数*。那样的话，根本*没有* `this` 可以返回。为了避开*这个*古怪的边界情况，我们直接记录 LoxFunction 表示的是不是初始化方法。于是，还得回头改几处创建 LoxFunction 的代码。

^code construct-function (1 before, 1 after)

对于普通函数声明，`isInitializer` 一律为 false。对于方法，我们检查它的名字。

^code interpreter-method-initializer (1 before, 1 after)

接着，在 `bind()` 里创建闭包，把 `this` 绑定给方法时，也要把原来那个方法的标志值传下去。

^code lox-function-bind-with-initializer (1 before, 1 after)

### 从 init() 返回 <!-- #returning-from-init -->

还没到可以松口气的时候。我们一直假定用户写的初始化器不会显式返回值，因为大多数构造器都不这么干。可要是用户偏偏这么写呢？

```lox
class Foo {
  init() {
    return "something else";
  }
}
```

这肯定达不到他们想要的效果，索性就把它定为静态错误。回到名称解析器，给 FunctionType 再添一种情况。

^code function-type-initializer (1 before, 1 after)

我们根据正在访问的方法的名字，判断解析的是不是初始化器。

^code resolver-initializer-type (1 before, 1 after)

稍后遍历到 `return` 语句时，检查记录函数类型的字段。如果在 `init()` 方法里试图返回一个值，就报错。

^code return-in-initializer (1 before, 1 after)

事情*还没*完。我们通过静态检查禁止了从初始化器返回一个*值*，可用户仍然可以用一条不带值的 `return` 提前退出。

```lox
class Foo {
  init() {
    return;
  }
}
```

这种写法有时候还挺有用，所以我们不想一禁了之。只要让它返回 `this`，把原来的 `nil` 换掉就行。到 LoxFunction 里改一改，很简单。

^code early-return-this (1 before, 1 after)

如果在初始化器里执行了 `return` 语句，我们还是返回 `this`，忽略语句本身带回来的值（它一定是 `nil`）。

呼！好长的一张待办清单。辛苦总算有了回报，小小的解释器一下子学会了一整套编程范式。类、方法、字段、`this`，还有构造器。咱们这门小语言，越来越有大人的模样了。

<div class="challenges">

## 挑战

1.  现在，实例上有了方法，但我们还没法定义可以直接在类对象本身上调用的“静态”方法。请加上这个功能。在方法前面加一个 `class` 关键字，表示这是个属于类对象的静态方法。

    ```lox
    class Math {
      class square(n) {
        return n * n;
      }
    }

    print Math.square(3); // 打印 "9"。
    ```

    怎么实现都行，Smalltalk 和 Ruby 用的“[元类][metaclasses]”（metaclass）就是一种特别优雅的做法。*提示一下，先让 LoxClass 继承 LoxInstance，再往下想。*

2.  大多数现代语言都支持“取值器”（getter）和“设值器”（setter）。它们是类的成员，用起来像在读写字段，实际上执行的却是用户定义的代码。请扩展 Lox，让它支持取值方法。声明这种方法时不写形参列表。访问同名属性时，就执行取值方法的方法体。

    ```lox
    class Circle {
      init(radius) {
        this.radius = radius;
      }

      area {
        return 3.141592653 * this.radius * this.radius;
      }
    }

    var circle = Circle(4);
    print circle.area; // 打印的结果约为 "50.2655"。
    ```

3.  Python 和 JavaScript 允许你在对象自身的方法之外自由访问它的普通字段。Ruby 和 Smalltalk 则把实例状态封装起来，只有类的方法才能访问原始字段，由类自己决定对外公开哪些状态。大多数静态类型语言提供 `private` 和 `public` 之类的修饰符，可以逐个成员指定类的哪些部分对外可见。

    这几种做法各有什么利弊？出于什么考虑，一门语言会偏向其中某一种？

[metaclasses]: https://en.wikipedia.org/wiki/Metaclass

</div>

<div class="design-note">

## 设计笔记：原型与语言的威力

这一章，我们引入了两种新的运行时实体，LoxClass 和 LoxInstance。前者存放对象的行为，后者存放状态。要是能直接在单个对象上，也就是在 LoxInstance 里定义方法呢？那就完全用不着 LoxClass 了。光靠 LoxInstance，就能同时表示对象的行为和状态。

没有类，我们还是希望能在多个实例之间复用行为。可以让一个 LoxInstance 直接把工作[*委托*][delegate]给另一个 LoxInstance，复用对方的字段和方法，有点儿像继承。

这样，用户就能用一群彼此关联的对象来构建程序，其中一些对象通过委托来体现彼此的共性。接受委托的对象充当“典型”或“原型”，其他对象在它的基础上进一步细化。运行时系统也就更简单了，内部只需要 LoxInstance 这一种结构。

这就是“[**原型**][proto]”（prototype）这个名称的由来。戴维·昂加尔（David Ungar）和兰德尔·史密斯（Randall Smith）在一门叫作 [Self][self] 的语言中发明了这种编程范式。他们从 Smalltalk 出发，沿着我们刚才这番思路一路想下去，看看到底能把它精简到什么地步。

很长一段时间里，原型只是学术界的一件新奇玩意儿。它很迷人，催生了不少有趣的研究，却没在更广阔的编程世界里激起多少水花。直到布伦丹·艾克（Brendan Eich）把原型塞进 JavaScript，而 JavaScript 转眼间就席卷了全世界。关于 JavaScript 里的原型，人们已经写了太多、太多的<span name="words">文章</span>。这究竟说明原型高明过人，还是说明它让人摸不着头脑？又或者两者皆有？至今还没个定论。

<aside name="words">

其中[有相当一部分][prototypes]，正是出自区区在下之手。

</aside>

我不打算在这里评判，一门语言究竟该不该用原型。我做过[基于原型的语言][finch]，也做过[基于类的语言][wren]，对两者的感受都挺复杂。我想谈谈的是，*简单*在一门语言里究竟扮演什么角色。

原型比类简单。实现语言的人少写一些代码，使用语言的人也少学、少理解几个概念。这就意味着原型更好吗？我们这帮语言迷，常常把极简主义捧上了天。在我看来，简单只是其中一个因素。我们真正想交到用户手里的是*威力*（power）。我给它下了这么个定义。

```text
威力 = 适用范围 × 易用程度 ÷ 复杂度
```

这几样都没法用数字精确衡量。我只是拿数学打个比方，无意真的算出个数来。

*   **适用范围**（breadth）指一门语言能让你表达多少种不同的东西。C 的适用范围很广，从操作系统到应用程序，再到游戏，哪儿都有它的身影。AppleScript 和 MATLAB 这类面向特定领域的语言，适用范围就窄一些。

*   **易用程度**（ease）看的是，让语言按你的意思办事，你能省多少力气。也可以叫“可用性”，只是这个词还牵扯了许多我并不想在这里谈的含义。“高级”语言通常比“低级”语言更易用。大多数语言都有自己的“纹理”，有些事顺着纹理做，表达起来就比别的事省劲。

*   **复杂度**（complexity）衡量的是一门语言有多庞大，运行时系统、核心库、工具、生态系统等都算在内。人们常说，某门语言的规范有多少页，或是有多少个关键字。归根结底，复杂度就是用户在这套系统里能高效干活之前，得往脑袋里装多少东西。它跟简单恰好相反。

[proto]: https://en.wikipedia.org/wiki/Prototype-based_programming

降低复杂度*确实*能增大威力。分母越小，结果就越大。我们直觉上觉得简单是件好事，道理就在这里。不过，降低复杂度时，得小心别赔上适用范围或易用程度，否则总的威力反而可能变小。要是把字符串从 Java 里拿掉，这门语言肯定会*更简单*，只怕它就不太擅长处理文本了，用起来也未必省事。

其中的诀窍，是找到那些可以去掉的*偶然复杂度*。有些语言特性，或者特性之间的相互作用，虽然增加了复杂度，却没能相应地拓宽适用范围或让语言更好用。该省掉的就是这些。

如果用户习惯把对象分门别类，按类别来组织程序，那么把类直接做进语言里，就能让这件事容易起来。希望省下的力气足够多，抵得过新增的复杂度。可要是用户压根儿不用你的语言干这种事，那就尽管把类省掉吧。

</div>

[delegate]: https://en.wikipedia.org/wiki/Prototype-based_programming#Delegation
[prototypes]: http://gameprogrammingpatterns.com/prototype.html
[self]: http://www.selflanguage.org/
[finch]: http://finch.stuffwithstuff.com/
[wren]: http://wren.io/
