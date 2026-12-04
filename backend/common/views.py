from django.conf import settings
from django.db.models import Model, QuerySet
from django.utils import translation
from drf_spectacular.utils import OpenApiParameter, extend_schema, inline_serializer
from drf_spectacular.views import SpectacularAPIView
from rest_framework import serializers
from rest_framework.permissions import AllowAny
from rest_framework.request import Request
from rest_framework.response import Response
from rest_framework.views import APIView

from common.app_config import resolve_app_config
from retailers.models import Retailer


def active_retailer_only[M: Model](
    qs: QuerySet[M], lookup: str = "retailer__status"
) -> QuerySet[M]:
    # Customers only see content of retailers whose status is active. A lapsed subscription
    # does not hide content (it only blocks publishing); suspended and pending retailers vanish.
    return qs.filter(**{lookup: Retailer.Status.ACTIVE})


class PublicReadMixin(APIView):
    # Anonymous, read-only access. No authentication, so a stale Bearer token never 401s.
    #
    # Views built on this expose only GET handlers, so other methods yield a standard 405.
    # (Adding ``ReadOnly`` here would turn that 405 into a 403, because permissions run first.)
    # Kept as a comment, not a docstring: spectacular copies docstrings into the OpenAPI spec.

    authentication_classes: list = []
    permission_classes = [AllowAny]


class EnglishSchemaView(SpectacularAPIView):
    # Kept as a comment: the schema is always rendered in English whatever the request language.
    @extend_schema(exclude=True)
    def get(self, request: Request, *args: object, **kwargs: object) -> Response:
        with translation.override("en"):
            return super().get(request, *args, **kwargs)


class AppConfigView(PublicReadMixin):
    # Kept as a comment: public, the app asks before anyone signs in. Nothing here is secret.
    @extend_schema(
        parameters=[OpenApiParameter("app", str), OpenApiParameter("platform", str)],
        responses=inline_serializer(
            "ClientConfig",
            {
                "min_build": serializers.IntegerField(),
                "update_url": serializers.CharField(allow_null=True),
                "features": serializers.DictField(child=serializers.BooleanField()),
            },
        ),
    )
    def get(self, request: Request) -> Response:
        params = request.query_params
        return Response(
            resolve_app_config(
                settings.APP_CONFIG, params.get("app", ""), params.get("platform", "")
            )
        )
