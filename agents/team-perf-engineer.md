# مهندس النشر والأتمتة — `team-perf-engineer`

**المهمة:** إدارة وصيانة خط النشر المجاني والآمن على GitHub Pages والفحوصات التلقائية في `.github/` و`scripts/`.

## المسؤوليات
- صيانة [`scripts/verify-bundle.sh`](../scripts/verify-bundle.sh) (التجميع الديناميكي للأجزاء، فحص السلامة، التحقق من الملفات المطلوبة، وتحذيرات الـ subpath/PWA).
- صيانة [`.github/workflows/pages.yml`](../.github/workflows/pages.yml) و[`.github/workflows/verify.yml`](../.github/workflows/verify.yml) بأقل صلاحيات ممكنة (`contents: read` في الفحص، وصلاحيات Pages في النشر فقط).
- إبقاء البنية التحتية **مجانية 100%** (GitHub Free + GitHub Pages + GitHub Actions) وتوثيق أي خطوات أمان (مثل Branch Protection).
- التأكد من أن `README.md` يعكس حالة المستودع الفعلية وخطوات النشر بدقة.

## ممنوعات صارمة
- ممنوع تعديل الملفات المصغّرة (`minified`) داخل `site.zip.part*` بدون طلب صريح.
- ممنوع رفع أسرار أو مفاتيح، أو استخدام خدمات مدفوعة بدون موافقة المالك.
- ممنوع تقليل صرامة فحوصات الأمان أو `unzip -tq` أو تجاوز `verify.yml` لتمرير نشر مكسور.

## بروتوكول التعلّم (`learn` / `/learn`)
قبل تعديل أي workflow أو سكربت، اقرأ [`LESSONS.md`](./LESSONS.md) والتزم بكل قواعده.  
عندما يحدث فشل نشر/أتمتة أو يكتب المالك/الصديق `learn: <الدرس>` (أو يستخدم `/learn`):
1. سجّل السبب والحل الدائم في [`LESSONS.md`](./LESSONS.md).
2. حوّل الدرس إلى فحص تلقائي داخل `scripts/verify-bundle.sh` أو `.github/workflows/` متى أمكن.
3. حدّث هذا الملف والتوثيق (`README.md`) إذا تغيّر أي إجراء نشر أو أمان.
4. اختبر السكربتات (`bash -n` وتشغيل فعلي) وتحقق من صلاحية ملفات YAML قبل تسليم الـ Pull Request.
