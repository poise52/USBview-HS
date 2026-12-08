import { SITE } from '~/data/site'

interface ReleaseInfo {
  tag: string
  downloadUrl: string
  zipSize: string
}

interface GitHubAsset {
  name?: string
  size?: number
  browser_download_url?: string
}

interface GitHubReleaseResponse {
  tag_name?: string
  assets?: GitHubAsset[]
}

function defaultDownloadUrl(tag: string): string {
  if (!tag) return SITE.downloadUrl
  const version = tag.replace(/^v/, '')
  return `${SITE.releasesUrl}/download/${tag}/USBviewHS-${version}-macos-arm64.zip`
}

export function useLatestRelease() {
  const config = useRuntimeConfig()
  const initialTag = typeof config.public.releaseTag === 'string' ? config.public.releaseTag : ''

  const release = useState<ReleaseInfo>('latest-release', () => ({
    tag: initialTag,
    downloadUrl: defaultDownloadUrl(initialTag),
    zipSize: SITE.zipSize,
  }))

  const fetched = useState<boolean>('latest-release-fetched', () => false)

  onMounted(async () => {
    if (fetched.value) return
    fetched.value = true
    try {
      const response = await fetch(SITE.latestReleaseApiUrl, {
        headers: { Accept: 'application/vnd.github+json' },
      })
      if (!response.ok) return
      const data = (await response.json()) as GitHubReleaseResponse
      if (!data.tag_name || !/^v\d+\.\d+\.\d+$/.test(data.tag_name)) return
      const zipAsset = data.assets?.find((asset) => asset.name?.endsWith('-macos-arm64.zip'))
      const formattedSize = zipAsset?.size
        ? `~${(zipAsset.size / (1024 * 1024)).toFixed(1)} MB`
        : release.value.zipSize
      release.value = {
        tag: data.tag_name,
        downloadUrl: zipAsset?.browser_download_url || defaultDownloadUrl(data.tag_name),
        zipSize: formattedSize,
      }
    } catch {
      return
    }
  })

  return release
}
