# frozen_string_literal: true

module RubyLLM
  module Providers
    class Bedrock
      module Embeddings
        # TODO: ideally shouldn't have to override the entire thing
        def embed(text, model:, dimensions:)
          payload = render_embedding_payload(text, model:, dimensions:)
          signature = sign_request("#{connection.connection.url_prefix}#{embedding_url(model:)}", payload:)

          response = @connection.post(embedding_url(model:), payload) do |req|
            req.headers.merge! build_headers(signature.headers, streaming: false)
          end

          parse_embedding_response(response, model:, text:)
        end

        module_function

        def embedding_url(model:)
          "model/#{model}/invoke"
        end

        def render_embedding_payload(text, model:, dimensions:)
          {
            model: model,
            input_type: "clustering",
            texts: [text].flatten,
            output_dimension: dimensions,
          }.compact
        end

        def parse_embedding_response(response, model:, text:)
          input_tokens = response.headers.fetch("x-amzn-bedrock-input-token-count", "0").to_i

          data = response.body
          vectors = data.dig("embeddings", "float")
          vectors = vectors.first if vectors.length == 1 && !text.is_a?(Array)

          Embedding.new(vectors:, model:, input_tokens:)
        end
      end
    end
  end
end
