> 朋友你能挑，家里人可真没得挑。甭管你认不认，人家都是你的亲人。你要不认，倒显得自个儿挺傻的。
>
> <cite>哈珀·李，<em>《杀死一只知更鸟》</em></cite>

这是我们最后一次给虚拟机添加新功能了。几乎整门 Lox 语言都已经装进了虚拟机，就差继承方法和调用超类方法这两件事。后面还剩[一章][optimization]，不过那一章不会引入任何新行为，<span name="faster">只是</span>让现有的东西跑得更快。走到这一章的末尾，你就有了一套完整的 Lox 实现。

<aside name="faster">

这个“只是”可没有说提速不重要的意思！毕竟，之所以费力气写第二套实现，做一台虚拟机，为的就是让它跑得比 jlox 快。要我说，前面这十五章，*章章*都可以算作“优化”。

</aside>

[optimization]: optimization.html

这一章里，有些内容会让你想起 jlox。解析 super 调用的办法基本一样，这回得结合 clox 那套用栈保存状态的机制来理解，稍微复杂些。至于怎样调用继承来的方法，这次我们有了个全然不同、也快得多的办法。

## 继承方法 <!-- #inheriting-methods -->

先从方法继承入手，这部分简单些。来复习一下 Lox 的继承语法。

```lox
class Doughnut {
  cook() {
    print "Dunk in the fryer.";
  }
}

class Cruller < Doughnut {
  finish() {
    print "Glaze with icing.";
  }
}
```

这里，扭结甜甜圈 Cruller 继承自甜甜圈 Doughnut，所以 Cruller 的实例也就有了继承来的 `cook()` 方法。哎，我在这儿啰唆什么呢？继承是怎么回事，你早就知道了。来编译这套新语法吧。

^code compile-superclass (2 before, 1 after)

编译完类名之后，如果下一个词法单元是 `<`，就说明有个超类子句。读掉表示超类名的标识符词法单元，然后调用 `variable()`。这个函数把刚读过的词法单元当作变量引用，生成加载变量值的代码。换句话说，生成的代码会按名字查找超类，再把它压栈。

接下来，调用 `namedVariable()`，生成代码，把新建的子类也加载到栈上，再跟上一条 `OP_INHERIT` 指令。这条指令把超类和新建的子类联系起来。上一章，我们定义了一条 `OP_METHOD` 指令，它往方法表里添加一个方法，从而修改已有的类对象。这里也差不多。`OP_INHERIT` 接过一个已有的类，让继承在它身上生效。

再看一眼刚才那个例子里的类声明。

```lox
class Cruller < Doughnut {
```

编译器会为这一行生成如下字节码。

<img src="image/superclasses/inherit-stack.png" alt="先定义全局变量 Cruller，再把超类 Doughnut 和子类 Cruller 依次压栈。图中画了两次弹栈，实际指令只弹出子类。" />

<div class="figure-caption">译注　原图在两个类下面都标了 POP!，但 OP_INHERIT 实际上只弹出子类 Cruller。超类 Doughnut 留在栈上，后面会用这个栈槽来存放局部变量 super。</div>

动手实现新的 `OP_INHERIT` 指令之前，先检查一种边界情况。

^code inherit-self (1 before, 1 after)

<span name="cycle">一个类</span>不能当自己的超类。除非你能找到个疯疯癫癫的核物理学家，再弄来一辆经过深度改装的德罗宁跑车，像《回到未来》里那样穿越时空，否则你可没法继承你自己。

<aside name="cycle">

有意思的是，按照我们实现方法继承的办法，就算允许继承关系里出现环，我想 clox 大概也不会出什么问题。这样做固然没什么*用处*，可我想也不至于崩溃或陷入死循环。

</aside>

### 执行继承指令 <!-- #executing-inheritance -->

现在来实现这条新指令。

^code inherit-op (1 before, 1 after)

不用操心操作数。需要的两个值，也就是超类和子类，都能从栈上找到。所以，反汇编起来很简单。

^code disassemble-inherit (1 before, 1 after)

真正干活儿的是解释器。

^code interpret-inherit (1 before, 1 after)

从栈顶往下，先是子类，再是超类。把两个都取到，接下来就该办继承的事了。走到这里，clox 和 jlox 分了道。在第一个解释器里，每个子类都保存着对超类的引用。访问方法时，如果在子类的方法表里没找到，就递归地沿着继承链向上，逐一查找各个祖先类的方法表，直到找到方法或走到继承链的顶端。

比如，在 Cruller 的一个实例上调用 `cook()`，jlox 得走这么一趟。

<img src="image/superclasses/jlox-resolve.png" alt="jlox 先查 Cruller 的方法表，没找到 cook()，再沿着超类引用找到 Doughnut，在那里找到了 cook()。" />

把这么多工作放在方法*调用*的时候做，实在有点儿重。速度慢不说，继承来的方法在祖先链上离得越远，找起来就越慢。性能可不怎么漂亮。

新办法快得多。声明子类时，我们把超类的方法表逐项复制到子类自己的方法表里。复制的只是表里的条目，超类和子类仍然共享方法闭包。以后*调用*方法，哪怕它是从超类继承来的，也能直接在子类自己的方法表里找到。继承不再给方法调用增加任何运行时开销。类声明一执行完，该做的活儿就全做完了。也就是说，调用继承来的方法，跟调用普通方法一样快，只查<span name="two">一次</span>方法表就行。

<img src="image/superclasses/clox-resolve.png" alt="clox 在 Cruller 的方法表里一次就找到了从 Doughnut 继承来的 cook()。" />

<aside name="two">

好吧，要说查哈希表，我想还是得查两次。因为首先要确认实例上没有同名字段遮蔽这个方法。

</aside>

有时我听人把这个技巧叫作“向下复制式继承”（copy-down inheritance）。它简单又快，不过跟多数优化一样，得满足一定条件才能用。Lox 能用这招，是因为 Lox 的类是*封闭的*。一旦类声明执行完毕，这个类有哪些方法，就再也不会变了。

在 Ruby、Python 和 JavaScript 这样的语言里，你可以<span name="monkey">撬开</span>已有的类，往里面塞几个新方法，甚至还能把方法删掉。那就会破坏这项优化。因为如果超类的改动发生在子类声明执行*之后*，子类就不会跟着变。用户本来期待继承关系能随时反映超类的最新状态，结果就跟预期不一样了。

<aside name="monkey">

要是程序跑着跑着，随时都能给类增删改换方法，你想想，分析起程序的行为来得有多麻烦。这种能力既强大又危险。

觉得它危险得有点儿*过了头*的人，给这招起了个不太好听的名字，叫“猴子补丁”（monkey patching）。还有个更不文雅的叫法，叫“拳打鸭子”（duck punching）。

<img src="image/superclasses/monkey.png" alt="一只戴着眼罩的猴子。连眼睛都打上了“补丁”。" />

</aside>

对我们来说，幸好 Lox 既不让给猴子打补丁，也不让挥拳打鸭子，尽可以放心地做这项优化。（喜欢这项特性的用户，大概就不觉得幸运了。）

那方法重写呢？把超类的方法复制进子类的方法表，不会跟子类自己的方法起冲突吗？好在不会。我们生成 `OP_INHERIT` 指令的时机，在创建子类的 `OP_CLASS` 指令之后，在编译任何方法声明、生成任何 `OP_METHOD` 指令之前。往下复制超类方法时，子类的方法表还是空的。子类如果重写了哪个方法，新方法就会覆盖表里继承来的那一项。

### 无效的超类 <!-- #invalid-superclasses -->

这个实现既简单又快，正是我喜欢的虚拟机代码。可它还不够健壮。用户完全可以拿一个压根儿不是类的对象来继承。

```lox
var NotClass = "So not a class";
class OhNo < NotClass {}
```

有点儿自尊心的程序员，当然不会写出这种代码。可架不住将来有些 Lox 用户就是没这点儿自尊心，咱们也得防着。加个简单的运行时检查就能解决。

^code inherit-non-class (1 before, 1 after)

如果根据超类子句里的标识符加载出来的值不是 ObjClass，就报告一个运行时错误，让用户知道我们对他和他写的代码作何评价。

## 保存超类 <!-- #storing-superclasses -->

有没有注意到，刚才给 clox 加上方法继承时，我们其实没给子类添过任何指向超类的引用？把继承来的方法复制完，超类就被忘得一干二净了。既然没必要留一个指向超类的引用，咱们就没留。

可要支持 super 调用，这样就不够了。子类<span name="may">有可能</span>重写超类的方法，所以我们得有办法直接找到超类的方法表。先不急着说用什么机制，来回顾一下 super 调用是怎样静态解析的。

<aside name="may">

说“有可能”也许太保守了。多半就是*已经*重写了吧。否则直接调用不就好了，何必费事用 `super` 呢？

</aside>

还记得写 jlox 那段悠闲的好时光吗？为了讲清楚 super 调用怎样分派，我给你看过[这个颇有点儿绕的例子][example]。

[example]: inheritance.html#semantics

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

在 `test()` 方法的函数体里，`this` 是 C 的一个实例。如果根据*接收者*的超类来解析 super 调用，我们就会去 C 的超类 B 里查找。可 super 调用的查找起点，是*写下这次 super 调用的那个类*的超类。这里，我们身处 B 的 `test()` 方法中，超类就是 A，所以程序应该打印“A method”。

可见，解析 super 调用时，查找方法的起点并不由运行时的实例动态决定。该用哪个超类，由调用写在什么地方静态决定，几乎就跟词法作用域一样。当初给 jlox 加继承时，我们就利用了这种静态性质，把超类存进了管理所有词法作用域的 Environment 结构里。解释器眼里的程序，差不多就像下面这样。

```lox
class A {
  method() {
    print "A method";
  }
}

var Bs_super = A;
class B < A {
  method() {
    print "B method";
  }

  test() {
    runtimeSuperCall(Bs_super, "method");
  }
}

var Cs_super = B;
class C < B {}

C().test();
```

每个子类都有个隐藏变量，存放对自己超类的引用。要发起 super 调用时，就从这个变量里取出超类，告诉运行时从那里开始查找方法。

clox 也走这条路。只不过，jlox 用的是分配在堆上的 Environment 类，字节码虚拟机用的是值栈和上值机制。底层机制略有不同，整体效果却是一样的。

### 用局部变量保存超类 <!-- #a-superclass-local-variable -->

编译器已经会生成把超类加载到栈上的代码了。我们不让它再占着一个临时值的位置，而是开一个新作用域，把这个栈槽变成局部变量。

^code superclass-variable (2 before, 2 after)

开一个新的词法作用域，是为了保证在同一作用域里声明两个类时，它们能各自用一个独立的局部变量来存放超类。这个变量每次都叫“super”，要是不给每个子类单开一个作用域，变量名就撞车了。

把这个变量命名为“super”，跟当初给 `this` 表达式所对应的隐藏局部变量取名“this”，是出于同一个理由。“super”是保留字，能保证编译器藏起来的变量不会跟用户自己定义的变量重名。

区别在于，编译 `this` 表达式时，手边恰好就有个词素为“this”的词法单元。这回没这么巧。于是我们加一个小小的辅助函数，为给定的<span name="constant">常量</span>字符串人工合成一个词法单元。

^code synthetic-token

<aside name="constant" class="bottom">

我特意说“常量字符串”，是因为词法单元不负责管理词素的内存。要是在这里用堆上分配的字符串，就没有人来释放它，内存也就泄漏了。C 字符串字面量通常放在可执行文件的常量数据区，整个程序运行期间都有效，不用我们释放，所以没问题。

</aside>

既然为超类变量开了一个局部作用域，就得把它关上。

^code end-superclass-scope (1 before, 2 after)

等类体和里面的方法都编译完了，再退出这个作用域，释放“super”占用的栈槽。这样，编译子类的任何方法时，这个变量都在作用域里。要是有方法捕获了它，退出作用域时，相应的上值也会照常关闭。我们还做了个没多大必要的小优化，只在*确有*超类子句时才创建这个作用域。相应地，也只有这种情况下才需要关闭作用域。

要记住这件事，在 `classDeclaration()` 里声明个小小的局部变量就行了。不过，用不了多久，编译器里的其他函数也得知道当前所在的类是不是子类。索性给以后的自己帮个忙，现在就把这条信息存进 ClassCompiler 的一个字段里。

^code has-superclass (2 before, 1 after)

刚初始化一个 ClassCompiler 时，先假定它编译的不是子类。

^code init-has-superclass (1 before, 1 after)

接下来，一旦看到超类子句，就知道现在编译的是个子类了。

^code set-has-superclass (1 before, 1 after)

有了这套机制，我们就能从子类的任何一个方法里，在运行时访问这个子类的超类对象。只需生成加载名为“super”的变量的代码。这个局部变量虽然声明在方法体之外，可我们已经支持上值了。虚拟机能在方法体里捕获它，甚至能在嵌套于方法内部的函数里捕获它。

## super 调用 <!-- #super-calls -->

运行时的准备工作就绪，可以来实现 super 调用了。照例，从前端走向后端，新语法打头阵。super 调用自然是以 `super` 关键字<span name="last">开头</span>的。

<aside name="last">

就是它了，朋友。这是你要往语法分析规则表里添的最后一项。

</aside>

^code table-super (1 before, 1 after)

表达式语法分析器遇到 `super` 词法单元时，控制权就跳到了一个新的分析函数。它的开头是这样的。

^code super

这跟编译 `this` 表达式的做法很不一样。`this` 可以单独构成一个表达式，`super` <span name="token">词法单元</span>却不行。跟在后面的点号和方法名，在语法上跟它是不可分割的整体。不过，圆括号括起来的实参列表却可以分开。跟普通方法访问一样，Lox 允许我们取出对超类方法的引用，像拿到一个闭包那样留着它，先不调用。

<aside name="token">

做个假设。要是光秃秃的 `super` 词法单元*也算*一个表达式，求值会得到什么样的对象呢？

</aside>

```lox
class A {
  method() {
    print "A";
  }
}

class B < A {
  method() {
    var closure = super.method;
    closure(); // 打印 "A"。
  }
}
```

换句话说，Lox 严格说来并没有 super *调用*表达式，只有 super *访问*表达式。想马上调用取到的结果，当然也行。所以，编译器遇到 `super` 词法单元时，先读掉紧随其后的 `.` 词法单元，再去找方法名。方法是按名字动态查找的，所以我们跟处理属性访问表达式时一样，用 `identifierConstant()` 把方法名这个词法单元的词素存进常量表。

读完这些词法单元，编译器接下来这么做。

^code super-get (1 before, 1 after)

要在*当前实例*上访问*超类的方法*，运行时得找出接收者，*还得*知道从哪个超类开始查找。第一次调用 `namedVariable()`，生成的代码会查找藏在“this”变量里的当前接收者，把它压栈。第二次调用 `namedVariable()`，生成的代码会从“super”变量里找到超类，再把它压到接收者上面。

最后，生成一条新的 `OP_GET_SUPER` 指令，操作数是方法名在常量表里的下标。一下子要记住这么多事，确实有点儿费脑筋。来看个具体的例子。

```lox
class Doughnut {
  cook() {
    print "Dunk in the fryer.";
    this.finish("sprinkles");
  }

  finish(ingredient) {
    print "Finish with " + ingredient;
  }
}

class Cruller < Doughnut {
  finish(ingredient) {
    // 不要彩糖粒，一律淋糖霜。
    super.finish("icing");
  }
}
```

为 `super.finish("icing")` 表达式生成的字节码，以及这些指令执行起来的情形，如下图所示。

<img src="image/superclasses/super-instructions.png" alt="先压入接收者和超类，用 OP_GET_SUPER 取出绑定方法，再压入实参 &quot;icing&quot;，执行 OP_CALL。方法返回 nil。" />

头三条指令给运行时备齐了执行 super 访问所需的三项信息。

1.  第一条指令把**实例**加载到栈上。

2.  第二条指令加载**查找方法的起点，也就是超类**。

3.  然后，新的 `OP_GET_SUPER` 指令把**要访问的方法名**编码在操作数里。

剩下的指令就是给实参列表求值、调用函数时用的那些普通字节码了。

马上就可以在解释器里实现新的 `OP_GET_SUPER` 指令了。不过在那之前，编译器还有几种错误要负责报告。

^code super-errors (1 before, 1 after)

super 调用只有在方法体里（或嵌套于方法里的函数中）才有意义，而且这个方法所属的类还得有超类。这两项条件都用 `currentClass` 来检查。如果它是 `NULL`，或者它指向的类没有超类，就报告相应的错误。

### 执行 super 访问 <!-- #executing-super-accesses -->

假定用户没有把 `super` 表达式写在不该写的地方，代码就从编译器来到了运行时。我们有一条新指令要处理。

^code get-super-op (1 before, 1 after)

反汇编它的方式跟其他以常量表下标为操作数的指令一样。

^code disassemble-get-super (1 before, 1 after)

你也许以为接下来会有场硬仗。其实，解释执行这条新指令，跟执行普通的属性访问差不多。

^code interpret-get-super (1 before, 1 after)

像访问属性时那样，先从常量表中读出方法名。接着把它传给 `bindMethod()`。这个函数到指定类的方法表里查找方法，再创建一个 ObjBoundMethod，把找到的闭包和当前实例绑在一起。

关键<span name="field">区别</span>在于，传给 `bindMethod()` 的究竟是*哪个*类。普通属性访问用 ObjInstance 自己所属的类，这样就有了我们想要的动态分派。对于 super 调用，我们用的是根据代码所在的类静态解析出来的超类。编译器已经贴心地把它安排在栈顶，等着我们去取。

把那个超类弹出栈，传给 `bindMethod()`。这样，从实例所属的类往上，直到这个超类为止（不包括它本身），沿途各层重写的方法都会被跳过。要是这个超类自己又从*它的*某个超类继承了方法，那些方法也照样能找到。

其他行为都一样。弹出超类之后，栈顶就剩下实例。`bindMethod()` 成功时，弹出实例，压入新的绑定方法。失败时，报告运行时错误，返回 `false`。这种情况下，我们就终止解释执行。

<aside name="field">

跟 `OP_GET_PROPERTY` 相比，还有一点不同。这里不用先查找可能遮蔽方法的字段。字段不参与继承，所以 `super` 表达式查找的总是方法。

假如 Lox 是一门基于原型的语言，用的是*委托*而非*继承*，那继承关系就不发生在一个*类*和另一个*类*之间了。实例会从其他实例继承（也就是“委托给”其他实例）。那样的话，字段也*可能*被继承，这里就得检查了。

</aside>

### 让 super 调用更快 <!-- #faster-super-calls -->

现在已经能访问超类方法了。得到的对象是个 ObjBoundMethod，可以继续调用，所以 super *调用*也能用了。跟上一章一样，写到这里，虚拟机就已经完整、正确地实现了这部分语义。

不过，跟上一章一样，速度也挺慢。每次 super 调用，我们又要在堆上分配一个 ObjBoundMethod，可多数时候，实参一求完值，`OP_CALL` 就会把绑定方法拆开、调用，然后丢掉。事实上，跟普通方法调用相比，super 调用更可能是这种情况。普通方法调用好歹还有可能是在调用存放在字段里的函数。可 super 调用查找的*一定*是方法，唯一的问题是，要不要马上调用它。

编译器只要看看超类方法名后面有没有左圆括号，就能回答这个问题。所以，咱们照搬上一章优化方法调用的那一招。删掉加载超类和生成 `OP_GET_SUPER` 的那两行代码，换成下面这些。

^code super-invoke (1 before, 1 after)

现在，先别急着生成后面的指令。看看接下来有没有圆括号括起来的实参列表。有的话，就编译它。再加载超类，生成一条新的 `OP_SUPER_INVOKE` 指令。这条<span name="superinstruction">超级指令</span>把 `OP_GET_SUPER` 和 `OP_CALL` 的行为合为一体，所以带两个操作数。一个是要查找的方法名在常量表里的下标，另一个是要传给方法的实参个数。

<aside name="superinstruction">

这条超级指令专门负责调用 *super*，可谓“超级超级指令”。我……对不起，这个笑话实在太冷了。

</aside>

反过来，要是没找到 `(`，就照先前的办法，把这个表达式编译成普通的 super 访问，生成一条 `OP_GET_SUPER`。

顺着编译流程往下走，第一站是定义新指令。

^code super-invoke-op (1 before, 1 after)

再往前一点儿，是让反汇编器认识它。

^code disassemble-super-invoke (1 before, 1 after)

super 调用指令跟 `OP_INVOKE` 用的是同一套操作数，所以复用同一个辅助函数来反汇编。最后，我们顺着这条流水线，来到了解释器里。

^code interpret-super-invoke (2 before, 1 after)

这几行代码，基本上就是在 `OP_INVOKE` 的实现里掺上了一小撮 `OP_GET_SUPER`。不过，栈上的布局有些变化。未经优化的 super 调用，在给调用的实参求值*之前*，就会弹出超类，把接收者换成封装了查找结果的 ObjBoundMethod。这样，执行到 `OP_CALL` 时，绑定方法就会在实参列表的*下方*，恰好是运行时执行闭包调用时预期的位置。

换成优化后的指令，顺序就稍有调整了。

<img src="image/superclasses/super-invoke.png" class="wide" alt="依次压入 Cruller 实例、实参 &quot;icing&quot; 和超类 Doughnut。OP_SUPER_INVOKE 弹出超类，留下实例和实参供 finish() 使用。" />

现在，查找超类方法已经成了*发起调用*的一部分，得先把各个实参的值压栈，才能去查找方法。最后压栈的是超类对象，所以它位于所有实参的上方。（译注：如果超类里找不到这个方法，优化前会在给实参求值之前报错，优化后则要到实参求值之后才报错。）

除此以外，行为大体上跟先用 `OP_GET_SUPER` 取出方法、再用 `OP_CALL` 调用它相同。先读出方法名和实参个数这两个操作数。再从栈顶弹出超类，好到它的方法表里查找方法。超类一弹出，栈上剩下的东西就恰好摆成了方法调用所需的样子。

把超类、方法名和实参个数传给现有的 `invokeFromClass()` 函数。它会到指定的类里查找指定的方法，试着用给定数量的实参调用它。找不到方法或调用失败，就返回 `false`，我们随即终止解释执行。否则，`invokeFromClass()` 会为方法闭包压入一个新的 CallFrame。这样一来，解释器缓存的 CallFrame 指针就不再指向当前帧了，得刷新一下 `frame`。

## 一台完整的虚拟机 <!-- #a-complete-virtual-machine -->

回头看看我们亲手做出了什么。按我的统计，大约是 2,500 行相当清爽直白的 C 代码。就是这么一个小程序，完整实现了 Lox 这门抽象层次相当高的语言。各式各样的表达式排满了整张优先级表，控制流语句也一应俱全。我们实现了变量、函数、闭包、类、字段、方法和继承。

更了不起的是，凡是有合适的 C 编译器的平台，这套实现都可以移植过去。它跑起来也够快，足以应付实际的生产用途。我们有一套单遍字节码编译器，一台紧凑高效、解释执行自有指令集的虚拟机。对象的表示很紧凑，变量有栈可放，无须一律在堆上分配内存。我们甚至还有一个精确式垃圾回收器。

现在就去翻翻 Lua、Python 或 Ruby 的实现吧。你会惊讶地发现，里面竟有那么多东西看起来似曾相识。你对编程语言工作原理的认识，已经实实在在地上了一个台阶，连带着对编程本身的理解也更深了。就好像从前你是个赛车手，现在你还能掀开引擎盖，自己修发动机了。

愿意的话，到这里就可以收工了。你手头的两套 Lox 实现都已完工，功能齐全。车造好了，爱往哪儿开就往哪儿开。可要是还想享受一番调校赛车的乐趣，在赛道上再快一点儿，后面还有一章。我们不会添加任何新功能，不过会用上几招经典的优化技巧，再榨出些性能来。要是觉得有意思，那就[接着读吧][opt]……

[opt]: optimization.html

<div class="challenges">

## 挑战

1.  面向对象编程有一条基本原则，类应该保证新创建的对象处于有效状态。放在 Lox 里，就是要定义一个初始化器，把实例的各个字段填好。有了继承，要维持这些不变式就复杂了，因为实例的状态必须同时满足继承链上每个类的要求。

    容易的部分，是记得在每个子类的 `init()` 方法里调用 `super.init()`。难的是字段。继承链上的两个类完全可能无意中选中同一个字段名。一旦撞了名，它们就会互相改写对方的字段，最后得到的实例可能已经处于错误状态。

    要是 Lox 由你来设计，你会处理这个问题吗？怎么处理？如果你打算修改语言，就把改动实现出来。

2.  向下复制式继承这项优化之所以成立，是因为 Lox 不允许在类声明之后再改动它的方法。因此，我们不用担心超类后来发生变化，子类里复制过来的方法却跟不上。

    另一些语言，比如 Ruby，*确实*允许事后修改类。这些语言的实现怎样在支持类修改的同时，保持高效的方法解析？

3.  [为 jlox 实现继承的那一章][inheritance]里有道挑战题，要你仿照 BETA 语言的做法来实现方法重写。再做一遍那道题，这次用 clox。下面是当初的题目。

    跟大多数面向对象语言一样，Lox 查找方法时从类层次结构的底部开始，一路向上。子类的方法优先于超类的方法。要在重写后的方法里调用超类的版本，就用 `super`。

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

    写 clox，除了要实现 Lox，还得让它跑得快。这回解这道挑战题时，试着把效率也考虑进去。

[inheritance]: inheritance.html
[inner]: http://journal.stuffwithstuff.com/2012/12/19/the-impoliteness-of-overriding-methods/
[beta]: https://beta.cs.au.dk/

</div>
