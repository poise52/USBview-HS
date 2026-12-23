module Main (main) where

import Control.Concurrent (threadDelay)
import Control.Exception (displayException, try)
import qualified Data.Text.Lazy.IO as TL
import Data.Time (getZonedTime, defaultTimeLocale, formatTime)
import Localize
import Output
import Registry
import System.Environment (getArgs)
import System.Exit (die)
import System.IO
import Topology

snapshot :: IO [Node]
snapshot = uncurry buildTree <$> readRegistry

usage :: String
usage = unlines ["usbview-hs [--dump-tree | --dump-json | --details | --storage | --network | --watch]",
                 "По умолчанию выводит дерево USB. --watch отслеживает изменения каждые 2 секунды."]

main :: IO ()
main = do
  hSetEncoding stdout utf8
  hSetEncoding stderr utf8
  args <- getArgs
  t <- loadCatalog
  let text = map (localize t) <$> snapshot
      subset ks empty = do
        out <- detailsText ((`elem` ks) . factKey) <$> text
        if null out then putStrLn (t empty) else putStr out
  case args of
    [] -> text >>= putStr . treeText t
    ["--dump-tree"] -> text >>= putStr . treeText t
    ["--dump-json"] -> snapshot >>= TL.putStrLn . snapshotJSON
    ["--details"] -> text >>= putStr . detailsText (const True)
    ["--storage"] -> subset storageKeys "Накопители USB не обнаружены."
    ["--network"] -> subset networkKeys "Сетевые адаптеры USB не обнаружены."
    ["--watch"] -> watch t text
    ["--help"] -> putStr usage
    ["-h"] -> putStr usage
    _ -> die usage
  where
    storageKeys = ["bsdName", "mediaSize", "mediaContent", "writable"]
    networkKeys = ["networkInterface", "mtu", "ethernetSpeed", "linkStatus", "macAddress"]

watch :: Translate -> IO [Node] -> IO ()
watch t text = do
  hSetBuffering stdout LineBuffering
  first <- try text
  case first of
    Left err -> hPutStrLn stderr (displayException (err :: IOError)) >> loop Nothing
    Right initial -> putStr (treeText t initial) >> loop (Just (deviceIndex initial))
  where
    loop previous = do
      threadDelay 2000000
      result <- try text
      case result of
        Left err -> hPutStrLn stderr (displayException (err :: IOError)) >> loop previous
        Right roots -> case previous of
          Nothing -> putStr (treeText t roots) >> loop (Just (deviceIndex roots))
          Just old -> do
            now <- formatTime defaultTimeLocale "%T" <$> getZonedTime
            let current = deviceIndex roots
            mapM_ (\(sign,n) -> putStrLn (unwords (filter (not . null)
              [now, sign, safeText (title n), safeText (subtitle n), "#" ++ show (nodeID n)])))
              (changes old current)
            loop (Just current)
