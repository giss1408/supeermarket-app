from django.conf import settings
from django.conf.urls.static import static
from django.contrib import admin
from django.http import HttpRequest, JsonResponse
from django.urls import include, path
from rest_framework.permissions import AllowAny

import common.openapi  # noqa: F401  (registers the bearerAuth scheme extension)
from common.views import AppConfigView, EnglishSchemaView

handler400 = "common.handlers.handler400"
handler403 = "common.handlers.handler403"
handler404 = "common.handlers.handler404"
handler500 = "common.handlers.handler500"


def healthz(request: HttpRequest) -> JsonResponse:
    return JsonResponse({"status": "ok"})


def readyz(request: HttpRequest) -> JsonResponse:
    """Readiness: the database and the shared cache answer. Only the names of what is down are
    returned, never the reason."""
    from django.core.cache import cache
    from django.db import connection

    down = []
    try:
        with connection.cursor() as cursor:
            cursor.execute("SELECT 1")
    except Exception:
        down.append("database")
    try:
        cache.set("readyz", "1", 5)
        if cache.get("readyz") != "1":
            down.append("cache")
    except Exception:
        down.append("cache")
    if down:
        return JsonResponse({"status": "unavailable", "down": down}, status=503)
    return JsonResponse({"status": "ok"})


urlpatterns = [
    path(
        "api/schema/",
        EnglishSchemaView.as_view(authentication_classes=[], permission_classes=[AllowAny]),
        name="schema",
    ),
    path("healthz", healthz),
    path("readyz", readyz),
    path("api/v1/app-config", AppConfigView.as_view(), name="app-config"),
    path("api/v1/", include("accounts.urls")),
    path("api/v1/", include("catalog.urls")),
    path("api/v1/", include("offers.urls")),
    path("api/v1/", include("stores.urls")),
    path("api/v1/", include("shopping.urls")),
    path("api/v1/", include("payments.urls")),
    path("api/v1/staff/", include("staff.urls")),
    path("api/v1/staff/", include("uploads.urls")),
    path("admin/", admin.site.urls),
    path("platform/", include("platform_admin.urls")),
]

# Local media is served by Django only in development (prod uses S3 or a real web server).
if settings.DEBUG:
    urlpatterns += static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)

# Prometheus scrape endpoint of the platform kit: answers 404 unless METRICS_TOKEN is set, then
# only to that bearer token. Caddy never routes it
# (infra/scripts/new-product.sh); the monitoring agent reads it on the private network.
try:
    from regisse_kit.django_observability import metrics_view

    urlpatterns += [path("metrics", metrics_view)]
except ImportError:  # the stand-alone VPS image has no kit
    pass
