> 从前，我们是海里一团团软乎乎的东西，后来变成了鱼，再后来是蜥蜴、老鼠，再后来是猴子，中间还当过几百种别的东西。这只手从前是一片鳍，这只手也曾长着爪子！在我这张人的嘴里，长着狼的尖牙、兔子凿子般的门牙，还有牛用来磨碎草料的臼齿！我们的血，和我们曾经生活过的大海一样咸！我们一害怕，身上的汗毛就竖了起来，跟当年还披着一身毛皮时一模一样。我们就是历史！一路演化到今天，我们从前的每一个模样，都还留在我们身上。
>
> <cite>特里·普拉切特，<em>《满满一帽子天空》</em></cite>

你敢相信吗？我们已经走到了[第二部分][part ii]的最后一章。第一个 Lox 解释器马上就要完工了。[上一章][previous chapter]那一大团面向对象的特性，彼此缠得实在太紧，我没法把它们一一拆开讲。好在总算抽出了一根线。这一章，我们就给 Lox 加上继承，把类的功能补齐。

[part ii]: a-tree-walk-interpreter.html
[previous chapter]: classes.html

继承在<span name="inherited">第一门</span>面向对象语言 [Simula][simula] 里就有了。早年，克里斯滕·尼高（Kristen Nygaard）和奥勒-约翰·达尔（Ole-Johan Dahl）发现，他们编写的模拟程序里，不同的类有许多共同之处。借助继承，就能让这些相似的部分共用同一份代码。

[simula]: https://en.wikipedia.org/wiki/Simula

<aside name="inherited">

也可以说，后来的那些语言都是从 Simula 那里*继承*了继承。哈哈！呃……不用赶，我这就走。

</aside>

## 超类与子类 <!-- #superclasses-and-subclasses -->

既然叫“继承”，你大概希望大家能把这个比喻用到底，直接叫“父类”和“子类”。可哪有这么省心的事。很早以前，C. A. R. 霍尔（C. A. R. Hoare）造了“<span name="subclass">子类</span>”（subclass）这个词，指在原有记录类型的基础上进一步细化出来的新记录类型。Simula 借用了这个词，指从另一个类继承而来的*类*。据我所知，直到 Smalltalk 出现，才有人把拉丁语前缀换成反义词，造出“超类”（superclass）来称呼关系的另一方。学过 C++ 的人可能还听过“基类”和“派生类”。这本书里，我主要用“超类”和“子类”。

<aside name="subclass">

拉丁语里的“super-”和“sub-”分别是“上”和“下”的意思。把继承树想成一张根在顶端的家谱，图上子类就在超类下方。更广泛地说，“sub-”可以表示某个大类之下的细分，也可以表示从属关系。比如动物学里的“亚纲”（subclass），就是在生物分类的“纲”（class）之下再细分一级。

在集合论里，子集（subset）包含于超集（superset）。超集拥有子集的全部元素，可能还有别的元素。集合论和编程语言在类型论这里相遇，于是有了“超类型”（supertype）和“子类型”（subtype）。

在静态类型的面向对象语言里，子类往往也是其超类的子类型。假设有个超类 Doughnut（甜甜圈）和一个子类 BostonCream（波士顿奶油甜甜圈）。每个 BostonCream 都是 Doughnut 的实例，可甜甜圈未必都是波士顿奶油口味的，比如还有拧成麻花状的扭结甜甜圈（Cruller）。

把一个类型想成该类型所有值的集合。既然每个 BostonCream 都是 Doughnut，那么所有 Doughnut 实例组成的集合，就包含所有 BostonCream 实例组成的集合。这样一来，BostonCream 既是子类，也是子类型，它的实例又构成一个子集。全都对上了。

<img src="image/inheritance/doughnuts.png" alt="波士顿奶油甜甜圈是甜甜圈的子类型，即 BostonCream &lt;: Doughnut。" />

</aside>

要让 Lox 支持继承，第一步是提供一种在声明类时指定超类的写法。各门语言的语法五花八门。C++ 和 C# 在子类名后面加一个 `:`，再跟上超类名。Java 把冒号换成了 `extends`。Python 把一个或多个超类的名字放在类名后面的圆括号里。Simula 则把超类名放在 `class` 关键字*之前*。

都写到这份上了，我不太想再给词法分析器加新的保留字或词法单元。我们没有 `extends`，连 `:` 都没有，干脆跟 Ruby 学，用小于号（`<`）吧。

```lox
class Doughnut {
  // 所有甜甜圈共有的功能……
}

class BostonCream < Doughnut {
  // 波士顿奶油甜甜圈特有的功能……
}
```

落实到文法里，就是在现有的 `classDecl` 规则里加上一个可选的子句。

```ebnf
classDecl      → "class" IDENTIFIER ( "<" IDENTIFIER )?
                 "{" function* "}" ;
```

类名后面可以写一个 `<`，再跟上超类名。超类子句是可选的，因为类并不*一定*要有超类。在 Java 里，除根类 Object 自身以外，所有类都直接或间接继承自 Object。Lox 没有这样的根类。因此，省略超类子句时，这个类就*没有*超类，连隐式的也没有。

我们要在类声明的 AST 节点里记下这项新语法。

^code superclass-ast (1 before, 1 after)

你可能有点儿意外，我们用 Expr.Variable 来保存超类名，没有直接存成 Token。文法虽然规定超类子句里的名字只能是单个标识符，可到了运行时，要把它当作一次变量访问来求值。早在语法分析阶段就把名字包装成 Expr.Variable，名称解析器也就有了可以关联解析结果的对象。

新的语法分析代码完全照着文法来写。

^code parse-superclass (1 before, 1 after)

分析完可能出现的超类子句，就把结果存进 AST。

^code construct-class-ast (2 before, 1 after)

如果没有读到超类子句，超类表达式就是 `null`。我们得确保后面每一遍处理都检查这种情况。首先是名称解析器。

^code resolve-superclass (1 before, 2 after)

类声明的 AST 节点多了一个子表达式，我们就走进去解析它。类通常在顶层声明，超类名很可能是个全局变量，所以大多数时候，这一步不会留下什么结果。不过，Lox 在块里也允许声明类，超类名可能指向一个局部变量。这时，我们就得确保它能得到正确解析。

哪怕没想捣乱，程序员有时也会写出稀奇古怪的代码。既然改到了这里，顺便得提防一个傻乎乎的边界情况。瞧。

```lox
class Oops < Oops {}
```

一个类怎么能继承自己呢？解释器有个基本前提，继承链中不能有环。最稳妥的做法是在静态分析时把它查出来，报错。

^code inherit-self (2 before, 1 after)

假设名称解析顺利通过，AST 就到了解释器手里。

^code interpret-superclass (1 before, 1 after)

类声明里如果有超类表达式，就对它求值。结果有可能是其他类型的对象，所以得在运行时检查一下，想拿来当超类的东西到底是不是个类。要是允许下面这种代码，可要出乱子。

```lox
var NotAClass = "I am totally not a class";

class Subclass < NotAClass {} // ?!
```

假定检查通过，我们继续。执行类声明时，要把类的语法表示，也就是它的 AST 节点，转换成运行时表示，也就是一个 LoxClass 对象。超类也得一路传给这个对象。我们把它传进构造器。

^code interpreter-construct-class (3 before, 1 after)

构造器把它存进一个字段。

^code lox-class-constructor (1 after)

字段声明在这里。

^code lox-class-superclass-field (1 before, 1 after)

这样一来，我们就能把一个类定义成另一个类的子类了。可有了超类，到底*有什么用*呢？

## 继承方法 <!-- #inheriting-methods -->

继承自另一个类，大体意味着，凡是对超类<span name="liskov">成立</span>的性质，对子类也该成立。在静态类型语言里，这句话包含的要求可不少。子*类*还得是子*类型*，内存布局也要安排妥当。这样，把子类实例传给一个期望接收超类实例的函数时，函数仍然能正确访问那些继承来的字段。

<aside name="liskov">

这条说得有点儿含糊的准则，有个更气派的名字，叫作[*里氏替换原则*][liskov]。在面向对象编程逐渐成形的年代，芭芭拉·利斯科夫（Barbara Liskov）在一次主题演讲中提出了它。

[liskov]: https://en.wikipedia.org/wiki/Liskov_substitution_principle

</aside>

Lox 是动态类型语言，我们的要求简单得多。说白了，能在超类实例上调用的某个方法，换成子类实例，应该照样能调用。换句话说，子类会从超类继承方法。

这正好符合继承的一个目标，让用户可以在不同的类之间复用代码。在我们的解释器里，实现起来简单得出奇。

^code find-method-recurse-superclass (3 before, 1 after)

还真就这么几行。在实例上查找方法时，如果在实例所属的类里没找到，就沿着超类链向上递归查找。试试看。

```lox
class Doughnut {
  cook() {
    print "Fry until golden brown.";
  }
}

class BostonCream < Doughnut {}

BostonCream().cook();
```

好了，只用了三行 Java 代码，继承的功能就完成了一半。

## 调用超类的方法 <!-- #calling-superclass-methods -->

在 `findMethod()` 里，我们*先*在当前类上查找方法，然后才沿着超类链往上走。如果子类和超类都有一个同名方法，就优先采用子类的那个。我们说，子类的方法**重写**（override）了超类的方法。这跟内层作用域里的变量遮蔽外层变量有点儿像。

如果子类想要彻底*替换*超类的某种行为，这样正好。可在实际编程中，子类往往只是想*细化*超类的行为。它既要做一些子类特有的工作，又想照样执行超类原来的那套逻辑。

可方法既然已经被子类重写，就没法再直接引用原来的方法了。如果子类方法按这个名字在当前实例上发起调用，结果只会递归调用自己。我们得有个办法说清楚，“我要调用这个方法，但请跳过我的重写版本，直接从我的超类开始找。”Java 用 `super` 来表达这个意思，Lox 也沿用这套语法。举个例子。

```lox
class Doughnut {
  cook() {
    print "Fry until golden brown.";
  }
}

class BostonCream < Doughnut {
  cook() {
    super.cook();
    print "Pipe full of custard and coat with chocolate.";
  }
}

BostonCream().cook();
```

运行这段程序，应该打印以下两行。先把甜甜圈炸到金黄，再灌满卡仕达酱，裹上巧克力。

```text
Fry until golden brown.
Pipe full of custard and coat with chocolate.
```

这里多了一种新的表达式。关键字 `super` 后面接一个点号和一个标识符，表示查找具有这个名字的方法。跟通过 `this` 调用方法时不同，这次查找从超类开始。

### 语法 <!-- #syntax -->

关键字 `this` 用起来像个神奇的变量，光这一个词法单元就能构成完整的表达式。可对于 `super`，后面的 `.` 和属性名都是 `super` 表达式不可分割的部分。你不能把一个光秃秃的 `super` 单独放在那儿。

```lox
print super; // 语法错误。
```

所以，给文法中 `primary` 规则新增的分支，也要把属性访问这一段包括进来。

```ebnf
primary        → "true" | "false" | "nil" | "this"
               | NUMBER | STRING | IDENTIFIER | "(" expression ")"
               | "super" "." IDENTIFIER ;
```

通常，我们写 `super` 表达式是为了调用方法。不过，跟普通方法一样，实参列表*不属于*这个表达式。一次超类方法*调用*，其实是一次超类方法*访问*，后面跟上一次函数调用。跟调用其他方法一样，你也可以先取到超类方法的引用，另找个时候再调用。

```lox
var method = super.cook;
method();
```

所以，`super` 表达式本身只需保存关键字 `super` 对应的词法单元，以及要查找的方法名。相应的<span name="super-ast">语法树节点</span>如下。

^code super-expr (1 before, 1 after)

<aside name="super-ast">

新节点的生成代码见[附录二][appendix-super]。

[appendix-super]: appendix-ii.html#super-expression

</aside>

照着文法，新增的语法分析代码放在现有的 `primary()` 方法里。

^code parse-super (2 before, 2 after)

看到开头的关键字 `super`，就知道遇到了一个 `super` 表达式。接着，读掉后面应该出现的 `.` 和方法名。

### 语义 <!-- #semantics -->

刚才我说，`super` 表达式从“超类”开始查找方法。可到底是*谁的*超类？凭直觉，你也许会说，就是 `this` 所指对象所属类的超类。毕竟，当前这个方法就是对着那个对象调用的。许多时候，这么做碰巧能得到正确的结果，可它并不总是对的。仔细看看这个例子。

```lox
class A {
  method() {
    print "A method";
  }
}

class B < A {
  method() {
    print "B method";
  }

  test() {
    super.method();
  }
}

class C < B {}

C().test();
```
把这个程序改写成 Java、C# 或 C++，都会打印“A method”。我们也希望 Lox 这么做。程序运行到 `test()` 的方法体里时，`this` 是 C 的一个实例。C 的超类是 B，可查找*不该*从 B 开始。否则，找到的就是 B 的 `method()`。

真正的查找起点，是*写下这个 `super` 表达式的那个类*的超类。在这个例子里，`test()` 定义在 B 里，所以其中的 `super` 表达式应该从 *B* 的超类 A 开始查找。

<span name="flow"></span>

<img src="image/inheritance/classes.png" alt="C 的实例调用从 B 继承的 test()，其中的 super.method() 会调用 A 的 method()。" />

<aside name="flow">

执行过程大致如下。

1. 我们在 C 的实例上调用 `test()`。

2. 进入从 B 继承来的 `test()` 方法。它又调用 `super.method()`。

3. B 的超类是 A，于是接着调用 A 的 `method()`，程序打印“A method”。

</aside>

所以，要对 `super` 表达式求值，就得找到写下这个表达式的那个类，拿到它的超类。麻烦的是，解释器执行到 `super` 表达式时，手边并没有现成的类定义可查。

我们*可以*给 LoxFunction 加一个字段，保存对方法所属的 LoxClass 的引用。解释器再记住当前正在执行的 LoxFunction。等遇到 `super` 表达式，就能顺藤摸瓜，先找到方法所属的 LoxClass，再拿到它的超类。

要把这么多东西一层层接起来，着实麻烦。[上一章][last chapter]支持 `this` 时，我们也碰到了类似的问题。当时，我们借助已有的环境和闭包机制，保存了对当前对象的引用。能不能用差不多的办法，保存对超类的引用呢<span name="rhetorical">？</span>嗯，要是不能，我大概也就不会提这茬了。所以……能。

<aside name="rhetorical">

真的有人喜欢听这种明知故问的话吗？

</aside>

[last chapter]: classes.html

有个重要区别。我们是在*取出*方法时绑定 `this` 的。同一个方法可以在不同的实例上调用，每个实例都得有自己的 `this`。可对于 `super` 表达式来说，超类是*类声明本身*所确定的。对同一个类对象来说，每次对其中某个 `super` 表达式求值，用的总是同一个超类。

这意味着，每次执行类定义时，只需为超类创建一次环境。就在定义方法之前，我们建一个新环境，把名字 `super` 绑定到这个类的超类上。

<img src="image/inheritance/superclass.png" alt="新环境把 super 绑定到超类，方法闭包指向这个环境。原图把超类画作 B。" />

接下来，我们为每个方法创建一个 LoxFunction 对象。它们的闭包捕获的都是这个环境。稍后，取出方法并绑定 `this` 时，超类环境就会成为这个绑定环境的父环境。调用方法时，环境链如下。

<img src="image/inheritance/environments.png" alt="从 test() 的函数体环境向外，依次是绑定 this 的环境、绑定 super 的环境和全局环境。" />

<div class="figure-caption">译注　两幅原图都把 super 标成了 B。对照上面的代码，test() 定义在 B 中，因此 super 应当指向 A。this 仍然指向 C 的实例。</div>

环节是挺多，不过我们一步一步来。在运行时创建环境之前，得先到名称解析器里处理好相应的作用域链。

^code begin-super-scope (2 before, 2 after)

如果类声明指定了超类，我们就创建一个包围着所有方法的新作用域。在这个作用域里，定义名字“super”。等类里的方法都解析完毕，就丢掉这个作用域。

^code end-super-scope (2 before, 1 after)

这里有个小小的优化。只有类*确实有*超类时，才为它创建超类环境。没有超类，建个环境也没东西可放，何必呢？

既然作用域链里已经定义了“super”，现在就能解析 `super` 表达式本身了。

^code resolve-super-expr

把 `super` 这个词法单元当成普通变量一样解析。解析结果告诉解释器，要沿环境链走多少步，才能到达保存超类的环境。

解释器里有一段与之对应的代码。执行子类定义时，我们创建一个新环境。

^code begin-superclass-environment (6 before, 2 after)

在这个环境里，存入一个指向超类的引用。现在已经到了运行时，拿到的可是实实在在代表超类的 LoxClass 对象了。然后，为每个方法创建 LoxFunction。这些函数的闭包会捕获当前环境，也就是刚才绑定了“super”的那个环境。如此一来，它们就能如我们所愿，一直保留着对超类的引用。做完这些，弹出这个环境。

^code end-superclass-environment (2 before, 2 after)

终于可以解释执行 `super` 表达式本身了。这里要配合的部分有好几个，我们分几步来写这个方法。

^code interpreter-visit-super

首先，做的是我们铺垫了半天的那件事。到正确的环境里查找“super”，拿到当前代码所在类的超类。

取出方法时，还得把 `this` 绑定到取出方法的那个对象上。对于 `doughnut.cook` 这样的表达式，给 `doughnut` 求值，得到的就是那个对象。在 `super.cook` 这样的 `super` 表达式里，接收者没有显式写出来。它就是当前方法里的 `this`。也就是说，变的是查找*方法*的起点，调用方法的*实例*仍然是 `this`。

麻烦的是，在 `super` 表达式里，没有现成的节点供名称解析器记录到 `this` 的距离。好在环境链的布局由我们说了算。绑定“this”的环境，总是紧挨着存放“super”的环境，正好在它里面一层。

^code super-find-this (2 before, 1 after)

沿着环境链少走一步，就能在里边那一层查到“this”。我承认，这段代码算不上多<span name="elegant">优雅</span>，不过它管用。

<aside name="elegant">

写一本把程序代码一行不落全印出来的书，意味着我连把这些取巧的地方藏起来，留作“读者练习”的机会都没有。

</aside>

现在，我们可以从超类开始查找方法，并把它绑定到实例上了。

^code super-find-method (2 before, 1 after)

这跟取值表达式查找方法的代码几乎一模一样。区别只在于，这次我们在超类上调用 `findMethod()`，通常则是在当前对象所属的类上调用。

基本就这些了。当然，还有一种可能，我们*找不到*这个方法。所以也要检查一下。

^code super-no-method (2 before, 2 after)

搞定！拿前面的 BostonCream 例子来试试吧。只要你我都没弄错，程序应该会先把甜甜圈炸好，再往里面灌奶油馅儿。

### 误用 super <!-- #invalid-uses-of-super -->

跟前面几项语言特性一样，用户写的代码正确时，我们的实现就能给出正确结果。可碰上写错的代码，解释器还经不住考验。尤其是下面这种。

```lox
class Eclair {
  cook() {
    super.cook();
    print "Pipe full of crème pâtissière.";
  }
}
```

这个类里有 `super` 表达式，却没有超类。运行时，对 `super` 表达式求值的代码假定“super”已经成功解析，在环境里一定找得到。这里可就要出事了。既然没有超类，自然也没有那层用来保存超类的外围环境。JVM 会抛出异常，咱们的解释器就这么倒下了。

其实，还有更简单的办法把 super 用错。

```lox
super.notEvenInAClass();
```

我们可以等到运行时，检查“super”有没有查找成功，再处理这类错误。可是，单看源码就能静态地判断出 Eclair 没有超类，所以在里面用 `super` 表达式一定行不通。同样，第二个例子里的 `super` 表达式压根儿就不在方法体里，这也一眼就能看出来。

Lox 虽然采用动态类型，我们也没打算把*所有事*都拖到运行时再办。用户要是犯了错，我们希望尽早帮他们发现。所以，我们在名称解析器里静态地报告这些错误。

首先，我们有一个枚举，记录当前访问的代码处在什么样的类里。给它加一种新情况。

^code class-type-subclass (1 before, 1 after)

借助这个枚举值，我们就能分清当前所在的类有没有超类。解析类声明时，如果声明的是子类，就把字段设为这个新值。

^code set-current-subclass (1 before, 1 after)

然后，解析 `super` 表达式时，检查当前所在的作用域是否允许用它。

^code invalid-super (1 before, 1 after)

要是不允许，哎呀，用户写错啦！

## 小结 <!-- #conclusion -->

做到了！刚才那几行错误处理，就是用 Java 实现 Lox 所需的最后一段代码。这可是一项了不起的<span name="superhero">成就</span>，你完全有理由为自己骄傲。过去这十来章里，我们用一千多行代码，学会并实现了……

* [词法单元与词法分析][4]
* [抽象语法树][5]
* [递归下降语法分析][6]
* 前缀表达式与中缀表达式
* 对象在运行时的表示
* [用访问者模式解释执行代码][7]
* [词法作用域][8]
* 存放变量的环境链
* [控制流][9]
* [带形参的函数][10]
* 闭包
* [变量的静态解析与错误检测][11]
* [类][12]
* 构造器
* 字段
* 方法
* 还有最后这一项，继承。

[4]: scanning.html
[5]: representing-code.html
[6]: parsing-expressions.html
[7]: evaluating-expressions.html
[8]: statements-and-state.html
[9]: control-flow.html
[10]: functions.html
[11]: resolving-and-binding.html
[12]: classes.html

<aside name="superhero">

<img src="image/inheritance/superhero.png" alt="披着斗篷的超级英雄自豪地亮出肌肉。箭头指着他，写着“就是你！”" />

</aside>

这一切都是我们从零开始，亲手做出来的。没有外部依赖，也没有什么神奇的工具。只有你和我、各自的文本编辑器、Java 标准库里的几个集合类，以及 JVM 运行时系统。

第二部分就此结束，不过这本书还没完。歇一歇吧。不妨写几个好玩的 Lox 程序，放到自己的解释器里跑跑。（也许你还想添几个原生函数，用来读取用户输入之类的。）等你养足精神，准备就绪，我们再踏上[下一段冒险之旅][next adventure]。

[next adventure]: a-bytecode-virtual-machine.html

<div class="challenges">

## 挑战

1.  Lox 只支持*单继承*。一个类最多有一个超类，这也是跨类复用方法的唯一途径。为了能更灵活地在类之间复用和共享功能，其他语言探索了许多做法，比如混入（mixin）、特质（trait）、多重继承、虚继承、扩展方法等。

    如果让你在 Lox 里加一项这样的功能，你会选哪个？为什么？要是你有胆量（都走到这一步了，肯定有），就动手把它加进去吧。

2.  跟大多数面向对象语言一样，Lox 查找方法时从类层次结构的底部开始，一路向上。子类的方法优先于超类的方法。要在重写后的方法里调用超类的版本，就用 `super`。

    [BETA][beta] 这门语言的[做法恰好相反][inner]。调用方法时，从类层次结构的*顶端*开始，沿着继承链*往下*走。超类的方法优先于子类的方法。为了调用子类的方法，超类方法可以调用 `inner`。它有点儿像反过来的 `super`，会接着调用继承链上往下走的下一个同名方法。

    子类在什么时候、什么地方可以细化超类的行为，由超类方法说了算。如果超类方法压根儿不调用 `inner`，子类就无从重写或修改超类的行为。

    去掉 Lox 现在的方法重写机制和 `super` 的行为，换成 BETA 的语义。简单说，规则如下。

    *   调用方法时，优先选用类的继承链上位置*最高*的同名方法。

    *   在方法体里调用 `inner` 时，从写下 `inner` 的类出发，沿继承链朝 `this` 所属的类往下找，选取最近一个定义了同名方法的子类里的版本。如果没有匹配的方法，`inner` 调用就什么也不做。

    举个例子。

    ```lox
    class Doughnut {
      cook() {
        print "Fry until golden brown.";
        inner();
        print "Place in a nice box.";
      }
    }

    class BostonCream < Doughnut {
      cook() {
        print "Pipe full of custard and coat with chocolate.";
      }
    }

    BostonCream().cook();
    ```

    应该依次打印下面三行，先炸至金黄，再灌馅、裹巧克力，最后装进漂亮的盒子里。

    ```text
    Fry until golden brown.
    Pipe full of custard and coat with chocolate.
    Place in a nice box.
    ```

3.  介绍 Lox 的那一章里，[我给你出过一道挑战题][challenge]，要你想几项你觉得 Lox 还缺少的功能。现在你已经会写解释器了，挑一项实现出来吧。

[challenge]: the-lox-language.html#challenges
[inner]: http://journal.stuffwithstuff.com/2012/12/19/the-impoliteness-of-overriding-methods/
[beta]: https://beta.cs.au.dk/

</div>
