"""Production health check and public school branding; private media stays private."""
import mimetypes
from pathlib import Path

from django.conf import settings
from django.http import FileResponse, Http404, JsonResponse
from django.urls import path
from django.utils._os import safe_join

from .urls import urlpatterns as app_patterns


def health(request):
    return JsonResponse({'status': 'ok'})


def school_branding(request, filename):
    root = (Path(settings.MEDIA_ROOT) / 'school_branding').resolve()
    image = Path(safe_join(root, filename)).resolve()
    content_type = mimetypes.guess_type(image.name)[0]
    if (not image.is_relative_to(root) or not image.is_file()
            or content_type not in {'image/png', 'image/jpeg', 'image/webp', 'image/gif', 'image/bmp'}):
        raise Http404
    try:
        response = FileResponse(image.open('rb'), content_type=content_type)
    except OSError as exc:
        raise Http404 from exc
    response['X-Content-Type-Options'] = 'nosniff'
    return response


urlpatterns = [
    path('health/', health, name='render-health'),
    *app_patterns,
    path('media/school_branding/<path:filename>', school_branding, name='render-school-branding'),
]
