"""Production health check; the school logo route comes from urls.py."""
from django.http import JsonResponse
from django.urls import path

from .urls import urlpatterns as app_patterns


def health(request):
    return JsonResponse({'status': 'ok'})


urlpatterns = [
    path('health/', health, name='render-health'),
    *app_patterns,
]
