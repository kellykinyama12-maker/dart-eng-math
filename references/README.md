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
- *Higher Engineering Mathematics*, John Bird (Routledge, 7th edition) is a
  commercial textbook and is **not** distributed with this repo. Get it from
  a library, O'Reilly Learning, or the publisher. Its chapter list was used
  only as a checklist of topics. Every explanation, example and exercise in
  these docs is original. If you want lots of drill exercises, the book has
  them. Its sections map onto these pages:

  | Bird section | Pages here |
  |---|---|
  | A Number and algebra | [algebra-toolkit.md](../doc/algebra-toolkit.md), [logs-and-exponentials.md](../doc/logs-and-exponentials.md), [binomial-from-scratch.md](../doc/binomial-from-scratch.md), [series.md](../doc/series.md), [root-finding.md](../doc/root-finding.md), [logic-and-sets.md](../doc/logic-and-sets.md) |
  | B Geometry and trigonometry | [trigonometry.md](../doc/trigonometry.md), [hyperbolic-functions.md](../doc/hyperbolic-functions.md) |
  | C Graphs | [algebra-toolkit.md](../doc/algebra-toolkit.md), [limits.md](../doc/limits.md), [integration-applications.md](../doc/integration-applications.md) |
  | D Complex numbers | [complex-numbers.md](../doc/complex-numbers.md), [euler-formula.md](../doc/euler-formula.md) |
  | E Matrices and determinants | [linear-algebra-from-scratch.md](../doc/linear-algebra-from-scratch.md) |
  | F Vector geometry | [vectors-3d.md](../doc/vectors-3d.md) |
  | G Differential calculus | [derivative-rules.md](../doc/derivative-rules.md), [multivariable-calculus.md](../doc/multivariable-calculus.md) |
  | H Integral calculus | [fundamental-theorem.md](../doc/fundamental-theorem.md), [integration.md](../doc/integration.md), [integration-applications.md](../doc/integration-applications.md) |
  | I Differential equations | [differential-equations.md](../doc/differential-equations.md), [series-solutions.md](../doc/series-solutions.md), [pdes.md](../doc/pdes.md) |
  | J Statistics and probability | [statistics-from-scratch.md](../doc/statistics-from-scratch.md), [statistical-inference.md](../doc/statistical-inference.md) |
  | K Laplace transforms | [laplace-transform.md](../doc/laplace-transform.md), [laplace.md](../doc/laplace.md) |
  | L Fourier series | [fourier-series.md](../doc/fourier-series.md), [fourier-transform.md](../doc/fourier-transform.md) |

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
