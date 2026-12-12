# References

Free textbooks downloaded from their official sources, for reading alongside
the [docs](../doc/README.md). The PDFs are **not** part of the library and are
excluded from version control (see [.gitignore](.gitignore)). Some of them are
licensed for personal use only, so don't republish them.

| File | Book | Licence | Official source | Pairs with |
|---|---|---|---|---|
| `mathematics-for-computer-science-mit.pdf` | *Mathematics for Computer Science*, Lehman, Leighton & Meyer (MIT, 2017) | CC BY-SA 3.0 | [MIT 6.042](https://courses.csail.mit.edu/6.042/spring18/mcs.pdf) | [number-theory.md](../doc/number-theory.md), [binomial-theorem.md](../doc/binomial-theorem.md), [binomial-applications.md](../doc/binomial-applications.md) |
| `mathematics-for-machine-learning.pdf` | *Mathematics for Machine Learning*, Deisenroth, Faisal & Ong (CUP, 2020) | Free for **personal use only**; no redistribution | [mml-book.github.io](https://mml-book.github.io/) | [linear-algebra.md](../doc/linear-algebra.md), [numerical-calculus.md](../doc/numerical-calculus.md), [statistics.md](../doc/statistics.md) |
| `linear-algebra-hefferon.pdf` | *Linear Algebra*, Jim Hefferon | Free; see the [author's licence page](https://hefferon.net/source.html) | [hefferon.net/linearalgebra](https://hefferon.net/linearalgebra/) | [linear-algebra.md](../doc/linear-algebra.md) |
| `openstax-calculus-volume-1.pdf` | *Calculus Volume 1*, OpenStax | CC BY-NC-SA 4.0 | [openstax.org](https://openstax.org/details/books/calculus-volume-1) | [derivatives.md](../doc/derivatives.md), [numerical-calculus.md](../doc/numerical-calculus.md), [root-finding.md](../doc/root-finding.md) |
| `openstax-calculus-volume-3.pdf` | *Calculus Volume 3*, OpenStax | CC BY-NC-SA 4.0 | [openstax.org](https://openstax.org/details/books/calculus-volume-3) | gradients and vectors in [numerical-calculus.md](../doc/numerical-calculus.md), [linear-algebra.md](../doc/linear-algebra.md) |
| `openstax-introductory-statistics.pdf` | *Introductory Statistics*, OpenStax | CC BY 4.0 | [openstax.org](https://openstax.org/details/books/introductory-statistics) | [statistics.md](../doc/statistics.md), [binomial-applications.md](../doc/binomial-applications.md) |

**Not downloaded:**

- *Calculus Volume 2*, OpenStax (CC BY-NC-SA 4.0). It covers integration
  techniques, sequences and series (including Taylor and Maclaurin series)
  and parametric curves, and pairs with [calculus.md](../doc/calculus.md)
  and [series.md](../doc/series.md). Its direct PDF link is not public, so
  download it from the
  [book page](https://openstax.org/details/books/calculus-volume-2).
- *Higher Engineering Mathematics* (John Bird) is a commercial textbook. Get it
  from a library, O'Reilly Learning, or the publisher.

## Re-downloading

```powershell
$dir = 'references'
curl.exe -L -o "$dir\mathematics-for-computer-science-mit.pdf" https://courses.csail.mit.edu/6.042/spring18/mcs.pdf
curl.exe -L -o "$dir\mathematics-for-machine-learning.pdf"     https://mml-book.github.io/book/mml-book.pdf
curl.exe -L -o "$dir\linear-algebra-hefferon.pdf"              https://jheffero.w3.uvm.edu/linearalgebra/book.pdf
curl.exe -L -o "$dir\openstax-calculus-volume-1.pdf"           https://assets.openstax.org/oscms-prodcms/media/documents/CalculusVolume1-OP.pdf
curl.exe -L -o "$dir\openstax-calculus-volume-3.pdf"           https://assets.openstax.org/oscms-prodcms/media/documents/CalculusVolume3-OP.pdf
curl.exe -L -o "$dir\openstax-introductory-statistics.pdf"     https://assets.openstax.org/oscms-prodcms/media/documents/IntroductoryStatistics-OP_i6tAI7e.pdf
```
