# تشغيل اختبارات الحالات

افتح PowerShell في مجلد المشروع وشغّل `./scripts/start-local.ps1`. الصفحة على `http://localhost:8083`.

استخدم `./scripts/test-mood.ps1 -Case CPU -Seconds 15` لاختبار حمل CPU حقيقي. يعرض الاختبار أعلى عينة مقاسة منذ بدايته ويحتفظ بها 15 ثانية بعد توقف الحمل.

يمكن استخدام `-Case Memory` أو `Disk` أو `Temperature` أو `Scared` أو `Sleeping` أو `Happy` أو `Network`. هذه الحالات تستخدم قيمًا محاكاة وتظهر علامة TEST MODE. لا تغيّر المحاكاة سجل القياسات الحقيقي. الشبكة لا تغيّر مزاج القضاعة.

شغّل `./scripts/test-mood.ps1 -Case All -Seconds 15` لتجربة الحالات بالتتابع. شغّل `./scripts/test-mood.ps1 -Case Reset` للرجوع إلى العرض الحي. إذا أردت إيقاف حمل CPU مبكرًا اضغط Ctrl+C في التيرمنال الذي شغّله.

الحدود في `config/settings.json`. وضع الاختبار يعطي CPU والذاكرة أولوية على انخفاض مساحة القرص. تبقى تنبيهات القرص الفعلية مفعلة. راجع `config/THRESHOLD_PROFILES.md` للحدود المقترحة للوضع العادي.

لإيقاف هذه النسخة شغّل `./scripts/stop-local.ps1`.
