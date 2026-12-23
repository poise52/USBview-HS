module Localize (Translate, loadCatalog, parseCatalog, localize) where

import Control.Exception (IOException, try)
import qualified Data.ByteString as BS
import Data.Foldable (asum)
import Data.List (stripPrefix)
import qualified Data.Map.Strict as Map
import Data.Maybe (fromMaybe, listToMaybe, mapMaybe)
import qualified Data.Text as T
import qualified Data.Text.Encoding as TE
import Data.Text.Encoding.Error (lenientDecode)
import System.Environment (lookupEnv)
import Topology

type Translate = String -> String

loadCatalog :: IO Translate
loadCatalog = lookupEnv "USBVIEW_STRINGS" >>= maybe (pure id) load
  where
    load file = either ignore (parseCatalog . TE.decodeUtf8With lenientDecode) <$> try (BS.readFile file)
    ignore :: IOException -> Translate
    ignore _ = id

parseCatalog :: T.Text -> Translate
parseCatalog text = \key -> Map.findWithDefault key key table
  where
    table = Map.fromList (mapMaybe (entry . T.unpack) (T.lines text))
    literal = listToMaybe . reads
    entry line = do
      (key, rest) <- literal line
      (translation, _) <- stripPrefix " = " rest >>= literal
      pure (key, translation)

localize :: Translate -> Node -> Node
localize t n = n { title = if kind n == Socket then prefixed ["Порт "] (title n) else title n,
                   facts = map fact (facts n), children = map (localize t) (children n) }
  where
    fact f = f { section = prefixed ["Интерфейс ", "Накопитель · ", "Сеть · "] (section f),
                 label = t (label f), value = translated (factKey f) (value f) }
    translated key v
      | key `elem` ["connectionActive", "writable", "linkStatus", "linkErrors",
                    "transportsActive", "transportsProvisioned", "transportsSupported"] = t v
      | key `elem` ["deviceClass", "interfaceClass"] = fromMaybe v (fill v "По интерфейсам · ")
      | otherwise = v
    prefixed prefixes s = fromMaybe (t s) (asum (map (fill s) prefixes))
    fill s prefix = substitute (t (prefix ++ "%@")) <$> stripPrefix prefix s
    substitute template v = T.unpack (T.replace (T.pack "%@") (T.pack v) (T.pack template))
